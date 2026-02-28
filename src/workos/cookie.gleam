import gleam/bit_array
import gleam/crypto
import gleam/dynamic/decode as decode
import gleam/http/cookie
import gleam/http/response
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import workos/config.{type Config}
import workos/types.{
  DecodeError,
  Organization,
  SessionData,
  SessionError,
  User,
  type Organization,
  type SessionData,
  type User,
  type WorkosError,
}

pub fn encode_session_cookie_value(
  config: Config,
  session: SessionData,
) -> String {
  session
  |> session_data_json
  |> json.to_string
  |> bit_array.from_string
  |> crypto.sign_message(bit_array.from_string(config.cookie_secret), crypto.Sha512)
}

pub fn decode_session_cookie_value(
  config: Config,
  signed_value: String,
  now_unix_seconds: Int,
) -> Result(SessionData, WorkosError) {
  use payload <- result.try(
    crypto.verify_signed_message(
      signed_value,
      bit_array.from_string(config.cookie_secret),
    )
    |> result.map_error(fn(_) { SessionError("Session cookie signature is invalid") }),
  )

  use payload <- result.try(
    bit_array.to_string(payload)
    |> result.map_error(fn(_) { SessionError("Session cookie payload was invalid UTF-8") }),
  )

  use session <- result.try(
    json.parse(payload, session_decoder())
    |> result.map_error(fn(_) { DecodeError("Session cookie payload was invalid JSON") }),
  )

  case session.expires_at <= now_unix_seconds {
    True -> Error(SessionError("Session has expired"))
    False -> Ok(session)
  }
}

pub fn put_session_cookie(
  response: response.Response(body),
  config: Config,
  session: SessionData,
) -> response.Response(body) {
  response.set_cookie(
    response,
    config.cookie_name,
    encode_session_cookie_value(config, session),
    cookie_attributes(config),
  )
}

pub fn clear_session_cookie(
  response: response.Response(body),
  config: Config,
) -> response.Response(body) {
  response.expire_cookie(response, config.cookie_name, cookie_attributes(config))
}

pub fn read_cookie(
  cookies: List(#(String, String)),
  cookie_name: String,
) -> Result(String, WorkosError) {
  cookies
  |> list.key_find(cookie_name)
  |> result.map_error(fn(_) { SessionError("Missing session cookie") })
}

fn cookie_attributes(config: Config) -> cookie.Attributes {
  cookie.Attributes(
    max_age: option.Some(config.cookie_max_age_seconds),
    domain: config.cookie_domain,
    path: option.Some(config.cookie_path),
    secure: config.cookie_secure,
    http_only: True,
    same_site: option.Some(config.cookie_same_site),
  )
}

fn session_data_json(session: SessionData) -> json.Json {
  json.object([
    #("access_token", json.string(session.access_token)),
    #(
      "refresh_token",
      json.nullable(session.refresh_token, json.string),
    ),
    #("expires_at", json.int(session.expires_at)),
    #("user", json.nullable(session.user, user_json)),
    #("organization", json.nullable(session.organization, organization_json)),
  ])
}

fn user_json(user: User) -> json.Json {
  json.object([
    #("id", json.string(user.id)),
    #("email", json.nullable(user.email, json.string)),
    #("first_name", json.nullable(user.first_name, json.string)),
    #("last_name", json.nullable(user.last_name, json.string)),
  ])
}

fn organization_json(org: Organization) -> json.Json {
  json.object([
    #("id", json.string(org.id)),
    #("name", json.nullable(org.name, json.string)),
    #("slug", json.nullable(org.slug, json.string)),
  ])
}

fn session_decoder() -> decode.Decoder(SessionData) {
  use access_token <- decode.field("access_token", decode.string)
  use refresh_token <-
    decode.optional_field(
      "refresh_token",
      option.None,
      decode.optional(decode.string),
    )
  use expires_at <- decode.field("expires_at", decode.int)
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
    SessionData(
      access_token: access_token,
      refresh_token: refresh_token,
      expires_at: expires_at,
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
