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
  DecodeError,
  HttpError,
  Organization,
  TokenResponse,
  User,
  type AuthCodeExchange,
  type Organization,
  type TokenResponse,
  type User,
  type WorkosError,
}

pub fn exchange_code(
  config: Config,
  exchange: AuthCodeExchange,
) -> Result(TokenResponse, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> config.authenticate_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS authenticate endpoint URL")
    }),
  )

  let body = authenticate_payload(config, exchange)
  let req =
    req
    |> request.set_method(http.Post)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(response.status, response.body))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, token_response_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS token payload") })
}

pub fn exchange_refresh_token(
  config: Config,
  refresh_token: String,
) -> Result(TokenResponse, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> config.authenticate_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS authenticate endpoint URL")
    }),
  )

  let body = refresh_token_payload(config, refresh_token)
  let req =
    req
    |> request.set_method(http.Post)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(response.status, response.body))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, token_response_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS token payload") })
}

fn authenticate_payload(config: Config, exchange: AuthCodeExchange) -> String {
  let base = [
    #("grant_type", json.string("authorization_code")),
    #("client_id", json.string(config.client_id)),
    #("client_secret", json.string(config.api_key)),
    #("code", json.string(exchange.code)),
    #("redirect_uri", json.string(config.redirect_uri)),
  ]
  let with_verifier = case exchange.code_verifier {
    option.Some(verifier) -> [#("code_verifier", json.string(verifier)), ..base]
    option.None -> base
  }
  with_verifier
  |> json.object
  |> json.to_string
}

fn refresh_token_payload(config: Config, refresh_token: String) -> String {
  [
    #("grant_type", json.string("refresh_token")),
    #("client_id", json.string(config.client_id)),
    #("client_secret", json.string(config.api_key)),
    #("refresh_token", json.string(refresh_token)),
  ]
  |> json.object
  |> json.to_string
}

fn token_response_decoder() -> decode.Decoder(TokenResponse) {
  use access_token <- decode.then(required_string_field("access_token", "accessToken"))
  use refresh_token <-
    decode.then(optional_string_field("refresh_token", "refreshToken"))
  use session_token <-
    decode.then(optional_string_field("session_token", "sessionToken"))
  use token_type <- decode.then(optional_string_field("token_type", "tokenType"))
  use expires_in <- decode.then(optional_int_field("expires_in", "expiresIn"))
  use user <-
    decode.optional_field(
      "user",
      option.None,
      decode.optional(user_decoder()),
    )
  use organization <-
    decode.optional_field(
      "organization",
      option.None,
      decode.optional(organization_decoder()),
    )

  decode.success(
    TokenResponse(
      access_token: access_token,
      refresh_token: refresh_token,
      session_token: session_token,
      token_type: token_type,
      expires_in: expires_in,
      user: user,
      organization: organization,
    ),
  )
}

fn user_decoder() -> decode.Decoder(User) {
  use id <- decode.field("id", decode.string)
  use email <-
    decode.optional_field(
      "email",
      option.None,
      decode.optional(decode.string),
    )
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
  decode.success(
    User(id: id, email: email, first_name: first_name, last_name: last_name),
  )
}

fn organization_decoder() -> decode.Decoder(Organization) {
  use id <- decode.field("id", decode.string)
  use name <-
    decode.optional_field(
      "name",
      option.None,
      decode.optional(decode.string),
    )
  use slug <-
    decode.optional_field(
      "slug",
      option.None,
      decode.optional(decode.string),
    )
  decode.success(Organization(id: id, name: name, slug: slug))
}

fn required_string_field(primary: String, fallback: String) -> decode.Decoder(String) {
  use value <- decode.optional_field(primary, option.None, decode.optional(decode.string))
  case value {
    option.Some(value) -> decode.success(value)
    option.None -> {
      use fallback_value <- decode.optional_field(
        fallback,
        option.None,
        decode.optional(decode.string),
      )
      case fallback_value {
        option.Some(value) -> decode.success(value)
        option.None -> decode.failure("", primary)
      }
    }
  }
}

fn optional_string_field(
  primary: String,
  fallback: String,
) -> decode.Decoder(option.Option(String)) {
  use value <- decode.optional_field(primary, option.None, decode.optional(decode.string))
  case value {
    option.Some(_) -> decode.success(value)
    option.None -> {
      use fallback_value <- decode.optional_field(
        fallback,
        option.None,
        decode.optional(decode.string),
      )
      decode.success(fallback_value)
    }
  }
}

fn optional_int_field(
  primary: String,
  fallback: String,
) -> decode.Decoder(option.Option(Int)) {
  use value <- decode.optional_field(primary, option.None, decode.optional(decode.int))
  case value {
    option.Some(_) -> decode.success(value)
    option.None -> {
      use fallback_value <- decode.optional_field(
        fallback,
        option.None,
        decode.optional(decode.int),
      )
      decode.success(fallback_value)
    }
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
