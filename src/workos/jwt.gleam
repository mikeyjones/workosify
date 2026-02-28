import gleam/dynamic/decode
import gleam/bool
import gleam/http/request
import gleam/httpc
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/time/timestamp
import gose/jwa
import gose/jwk
import gose/jwt as gose_jwt
import workos/config.{type Config}
import workos/types.{
  type JwtClaims, type WorkosError, AuthenticationError, DecodeError, HttpError,
  JwtClaims, JwtError,
}

type DecodedJwtClaims {
  DecodedJwtClaims(
    aud: option.Option(List(String)),
    claims: JwtClaims,
  )
}

pub fn extract_bearer_token(
  headers: List(#(String, String)),
) -> Result(String, WorkosError) {
  use authorization_header <- result.try(
    list.key_find(headers, "authorization")
    |> result.map_error(fn(_) {
      AuthenticationError("Missing Authorization header")
    }),
  )

  use #(scheme, token) <- result.try(
    string.split_once(authorization_header, on: " ")
    |> result.map_error(fn(_) {
      AuthenticationError("Authorization header must be Bearer token")
    }),
  )

  case string.lowercase(scheme) == "bearer" && string.trim(token) != "" {
    True -> Ok(string.trim(token))
    False ->
      Error(AuthenticationError("Authorization header must be Bearer token"))
  }
}

pub fn fetch_jwks_keys(
  config: Config,
) -> Result(List(jwk.Jwk), WorkosError) {
  use req <- result.try(
    request.to(config.jwks_url(config))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS JWKS URL") }),
  )
  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to fetch WorkOS JWKS") }),
  )

  case response.status != 200 {
    True -> Error(HttpError("WorkOS JWKS endpoint returned non-200 response"))
    False -> {
      use raw_keys <- result.try(
        json.parse(
          response.body,
          decode.at(["keys"], decode.list(decode.dynamic)),
        )
        |> result.map_error(fn(_) {
          DecodeError("WorkOS JWKS payload was invalid JSON")
        }),
      )
      // WorkOS JWKS often includes x5* certificate fields; gose rejects these.
      // Parse out only RSA signing key fields needed for signature verification.
      let keys = list.filter_map(raw_keys, parse_workos_rsa_jwk)
      case keys {
        [] ->
          Error(
            DecodeError(
              "WorkOS JWKS payload had no usable signing keys for JWT verification",
            ),
          )
        _ -> Ok(keys)
      }
    }
  }
}

fn parse_workos_rsa_jwk(dynamic: decode.Dynamic) -> Result(jwk.Jwk, Nil) {
  let decoder = {
    use kty <- decode.field("kty", decode.string)
    use n <- decode.field("n", decode.string)
    use e <- decode.field("e", decode.string)
    use kid <- decode.optional_field("kid", option.None, decode.optional(decode.string))
    use alg <- decode.optional_field("alg", option.None, decode.optional(decode.string))
    decode.success(#(kty, n, e, kid, alg))
  }

  case decode.run(dynamic, decoder) {
    Error(_) -> Error(Nil)
    Ok(#(kty, n, e, kid, alg)) -> {
      use <- bool.guard(when: kty != "RSA", return: Error(Nil))

      let fields = [#("kty", json.string("RSA")), #("n", json.string(n)), #("e", json.string(e))]
      let fields = case kid {
        option.Some(value) -> [#("kid", json.string(value)), ..fields]
        option.None -> fields
      }
      let fields = case alg {
        option.Some(value) -> [#("alg", json.string(value)), ..fields]
        option.None -> fields
      }

      jwk.from_json(json.to_string(json.object(fields)))
      |> result.replace_error(Nil)
    }
  }
}

pub fn verify_access_token(
  config: Config,
  token: String,
  now_unix_seconds: Int,
) -> Result(JwtClaims, WorkosError) {
  use keys <- result.try(fetch_jwks_keys(config))
  verify_access_token_with_keys(config, token, keys, now_unix_seconds)
}

pub fn verify_access_token_with_keys(
  config: Config,
  token: String,
  keys: List(jwk.Jwk),
  now_unix_seconds: Int,
) -> Result(JwtClaims, WorkosError) {
  let issuers = expected_issuers(config)
  verify_with_issuers(issuers, config, token, keys, now_unix_seconds)
}

fn verify_with_issuers(
  issuers: List(String),
  config: Config,
  token: String,
  keys: List(jwk.Jwk),
  now_unix_seconds: Int,
) -> Result(JwtClaims, WorkosError) {
  case issuers {
    [] -> Error(JwtError("No expected issuers configured"))
    [issuer, ..rest] -> {
      case verify_with_issuer(config, token, keys, now_unix_seconds, issuer) {
        Ok(claims) -> Ok(claims)
        Error(JwtError(detail)) -> {
          case string.contains(detail, "IssuerMismatch") && rest != [] {
            True -> verify_with_issuers(rest, config, token, keys, now_unix_seconds)
            False -> Error(JwtError(detail))
          }
        }
        Error(error) -> Error(error)
      }
    }
  }
}

fn expected_issuers(config: Config) -> List(String) {
  let base_issuer = normalize_issuer(config.jwt_issuer)
  let client_scoped_issuer =
    normalize_issuer(config.api_base_url)
    <> "user_management/"
    <> config.client_id

  let other_issuers = case base_issuer == client_scoped_issuer {
    True -> []
    False -> [client_scoped_issuer]
  }

  [base_issuer, ..other_issuers]
}

fn normalize_issuer(issuer: String) -> String {
  case string.ends_with(issuer, "/") {
    True -> issuer
    False -> issuer <> "/"
  }
}

fn verify_with_issuer(
  config: Config,
  token: String,
  keys: List(jwk.Jwk),
  now_unix_seconds: Int,
  issuer: String,
) -> Result(JwtClaims, WorkosError) {
  let now = timestamp.from_unix_seconds(now_unix_seconds)
  let algorithm = jwa.JwsRsaPkcs1(jwa.RsaPkcs1Sha256)
  let options =
    gose_jwt.default_validation()
    |> fn(options) {
      gose_jwt.JwtValidationOptions(
        ..options,
        issuer: option.Some(issuer),
        // WorkOS access tokens may omit aud. We validate it manually if present.
        audience: option.None,
      )
    }

  use verifier <- result.try(
    gose_jwt.verifier(algorithm, keys:, options:)
    |> result.map_error(fn(error) { JwtError(string.inspect(error)) }),
  )
  use verified <- result.try(
    gose_jwt.verify_and_validate(verifier, token, now)
    |> result.map_error(fn(error) { JwtError(string.inspect(error)) }),
  )
  use claims <- result.try(
    gose_jwt.decode(verified, jwt_claims_decoder())
    |> result.map_error(fn(error) { JwtError(string.inspect(error)) }),
  )

  use _ <- result.try(validate_optional_audience(claims.aud, config.jwt_audience))

  case claims.claims.exp <= now_unix_seconds {
    True -> Error(AuthenticationError("JWT has expired"))
    False -> Ok(claims.claims)
  }
}

fn validate_optional_audience(
  token_audience: option.Option(List(String)),
  expected_audience: String,
) -> Result(Nil, WorkosError) {
  case token_audience {
    option.None -> Ok(Nil)
    option.Some(audiences) ->
      case list.contains(audiences, expected_audience) {
        True -> Ok(Nil)
        False ->
          Error(
            JwtError(
              "AudienceMismatch(expected="
              <> expected_audience
              <> ", actual="
              <> string.inspect(audiences)
              <> ")",
            ),
          )
      }
  }
}

fn jwt_claims_decoder() -> decode.Decoder(DecodedJwtClaims) {
  use sub <- decode.field("sub", decode.string)
  use sid <- decode.field("sid", decode.string)
  use iss <- decode.field("iss", decode.string)
  use exp <- decode.field("exp", decode.int)
  use aud <- decode.optional_field(
    "aud",
    option.None,
    decode.optional(
      decode.one_of(
        decode.list(decode.string),
        [decode.map(decode.string, list.wrap)],
      ),
    ),
  )
  use iat <- decode.optional_field(
    "iat",
    option.None,
    decode.optional(decode.int),
  )
  use jti <- decode.optional_field(
    "jti",
    option.None,
    decode.optional(decode.string),
  )
  use act_sub <- decode.optional_field(
    "act",
    option.None,
    decode.optional(actor_sub_decoder()),
  )
  use org_id <- decode.optional_field(
    "org_id",
    option.None,
    decode.optional(decode.string),
  )
  use role <- decode.optional_field(
    "role",
    option.None,
    decode.optional(decode.string),
  )
  use permissions <- decode.optional_field(
    "permissions",
    [],
    decode.list(decode.string),
  )
  use roles <- decode.optional_field(
    "roles",
    [],
    decode.list(decode.string),
  )
  use entitlements <- decode.optional_field(
    "entitlements",
    [],
    decode.list(decode.string),
  )

  decode.success(
    DecodedJwtClaims(
      aud: aud,
      claims: JwtClaims(
        sub: sub,
        sid: sid,
        iss: iss,
        exp: exp,
        iat: iat,
        jti: jti,
        act_sub: act_sub,
        org_id: org_id,
        role: role,
        roles: roles,
        permissions: permissions,
        entitlements: entitlements,
      ),
    ),
  )
}

fn actor_sub_decoder() -> decode.Decoder(String) {
  use sub <- decode.field("sub", decode.string)
  decode.success(sub)
}
