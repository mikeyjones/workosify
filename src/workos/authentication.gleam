import gleam/dynamic/decode as decode
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/option
import gleam/result
import gleam/string
import workos/config.{type Config}
import workos/types.{
  AuthenticationResponse,
  DecodeError,
  HttpError,
  Impersonator,
  ManagedUser,
  type AuthenticateWithCode,
  type AuthenticateWithEmailVerification,
  type AuthenticateWithMagicAuth,
  type AuthenticateWithOrganizationSelection,
  type AuthenticateWithPassword,
  type AuthenticateWithRefreshToken,
  type AuthenticateWithTotp,
  type AuthenticationResponse,
  type Impersonator,
  type ManagedUser,
  type WorkosError,
}

pub fn authenticate_with_code(
  config: Config,
  input: AuthenticateWithCode,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "authorization_code",
    [
      #("code", json.string(input.code)),
    ]
    |> append_optional_string_field("code_verifier", input.code_verifier)
    |> append_optional_string_field("invitation_token", input.invitation_token)
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_email_verification(
  config: Config,
  input: AuthenticateWithEmailVerification,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "urn:workos:oauth:grant-type:email-verification:code",
    [
      #("code", json.string(input.code)),
      #(
        "pending_authentication_token",
        json.string(input.pending_authentication_token),
      ),
    ]
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_magic_auth(
  config: Config,
  input: AuthenticateWithMagicAuth,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "urn:workos:oauth:grant-type:magic-auth:code",
    [
      #("code", json.string(input.code)),
      #("email", json.string(input.email)),
    ]
    |> append_optional_string_field("invitation_token", input.invitation_token)
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_organization_selection(
  config: Config,
  input: AuthenticateWithOrganizationSelection,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "urn:workos:oauth:grant-type:organization-selection",
    [
      #(
        "pending_authentication_token",
        json.string(input.pending_authentication_token),
      ),
      #("organization_id", json.string(input.organization_id)),
    ]
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_password(
  config: Config,
  input: AuthenticateWithPassword,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "password",
    [
      #("email", json.string(input.email)),
      #("password", json.string(input.password)),
    ]
    |> append_optional_string_field("invitation_token", input.invitation_token)
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_refresh_token(
  config: Config,
  input: AuthenticateWithRefreshToken,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "refresh_token",
    [
      #("refresh_token", json.string(input.refresh_token)),
    ]
    |> append_optional_string_field("organization_id", input.organization_id)
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn authenticate_with_totp(
  config: Config,
  input: AuthenticateWithTotp,
) -> Result(AuthenticationResponse, WorkosError) {
  authenticate(
    config,
    "urn:workos:oauth:grant-type:mfa-totp",
    [
      #("code", json.string(input.code)),
      #(
        "authentication_challenge_id",
        json.string(input.authentication_challenge_id),
      ),
      #(
        "pending_authentication_token",
        json.string(input.pending_authentication_token),
      ),
    ]
    |> append_optional_string_field("ip_address", input.ip_address)
    |> append_optional_string_field("user_agent", input.user_agent),
  )
}

pub fn parse_authentication_response_json(
  body: String,
) -> Result(AuthenticationResponse, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, authentication_response_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS authentication response payload")
  })
}

fn authenticate(
  config: Config,
  grant_type: String,
  fields: List(#(String, json.Json)),
) -> Result(AuthenticationResponse, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> config.authenticate_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS authenticate endpoint URL")
    }),
  )

  let body =
    [
      #("client_id", json.string(config.client_id)),
      #("client_secret", json.string(config.api_key)),
      #("grant_type", json.string(grant_type)),
      ..fields
    ]
    |> json.object
    |> json.to_string

  let req =
    req
    |> request.set_method(http.Post)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(response.status, response.body))
  parse_authentication_response_json(response.body)
}

fn authentication_response_decoder() -> decode.Decoder(AuthenticationResponse) {
  use user <- decode.field("user", managed_user_decoder())
  use organization_id <-
    decode.optional_field(
      "organization_id",
      option.None,
      decode.optional(decode.string),
    )
  use access_token <-
    decode.optional_field(
      "access_token",
      option.None,
      decode.optional(decode.string),
    )
  use refresh_token <-
    decode.optional_field(
      "refresh_token",
      option.None,
      decode.optional(decode.string),
    )
  use authentication_method <-
    decode.optional_field(
      "authentication_method",
      option.None,
      decode.optional(decode.string),
    )
  use impersonator <-
    decode.optional_field(
      "impersonator",
      option.None,
      decode.optional(impersonator_decoder()),
    )

  decode.success(
    AuthenticationResponse(
      user: user,
      organization_id: organization_id,
      access_token: access_token,
      refresh_token: refresh_token,
      authentication_method: authentication_method,
      impersonator: impersonator,
    ),
  )
}

fn managed_user_decoder() -> decode.Decoder(ManagedUser) {
  use id <- decode.field("id", decode.string)
  use email <- decode.field("email", decode.string)
  use first_name <-
    decode.optional_field(
      "first_name",
      option.None,
      decode.optional(decode.string),
    )
  use last_name <-
    decode.optional_field(
      "last_name",
      option.None,
      decode.optional(decode.string),
    )
  use email_verified <- decode.field("email_verified", decode.bool)
  use profile_picture_url <-
    decode.optional_field(
      "profile_picture_url",
      option.None,
      decode.optional(decode.string),
    )
  use last_sign_in_at <-
    decode.optional_field(
      "last_sign_in_at",
      option.None,
      decode.optional(decode.string),
    )
  use external_id <-
    decode.optional_field(
      "external_id",
      option.None,
      decode.optional(decode.string),
    )
  use locale <- decode.optional_field("locale", option.None, decode.optional(decode.string))
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)

  decode.success(
    ManagedUser(
      id: id,
      email: email,
      first_name: first_name,
      last_name: last_name,
      email_verified: email_verified,
      profile_picture_url: profile_picture_url,
      last_sign_in_at: last_sign_in_at,
      external_id: external_id,
      locale: locale,
      created_at: created_at,
      updated_at: updated_at,
    ),
  )
}

fn impersonator_decoder() -> decode.Decoder(Impersonator) {
  use email <- decode.optional_field("email", option.None, decode.optional(decode.string))
  use reason <- decode.optional_field("reason", option.None, decode.optional(decode.string))
  decode.success(Impersonator(email: email, reason: reason))
}

fn append_optional_string_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(String),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, json.string(value)), ..fields]
    option.None -> fields
  }
}

fn ensure_success_response(status: Int, body: String) -> Result(Nil, WorkosError) {
  case status < 200 || status >= 300 {
    False -> Ok(Nil)
    True ->
      Error(
        HttpError(
          "WorkOS authenticate request failed with status "
          <> int.to_string(status)
          <> ": "
          <> decode_error_detail(body),
        ),
      )
  }
}

fn decode_error_detail(body: String) -> String {
  case json.parse(body, error_response_decoder()) {
    Ok(detail) -> detail
    Error(_) -> string.slice(body, at_index: 0, length: 300)
  }
}

fn error_response_decoder() -> decode.Decoder(String) {
  use error <- decode.optional_field("error", option.None, decode.optional(decode.string))
  use description <-
    decode.optional_field(
      "error_description",
      option.None,
      decode.optional(decode.string),
    )
  use message <-
    decode.optional_field(
      "message",
      option.None,
      decode.optional(decode.string),
    )

  let parts = []
  let parts = case error {
    option.Some(value) -> ["error=" <> value, ..parts]
    option.None -> parts
  }
  let parts = case description {
    option.Some(value) -> ["description=" <> value, ..parts]
    option.None -> parts
  }
  let parts = case message {
    option.Some(value) -> ["message=" <> value, ..parts]
    option.None -> parts
  }

  decode.success(case parts {
    [] -> "Unexpected error response body"
    _ -> string.join(parts, with: ", ")
  })
}
