import gleam/dynamic/decode as decode
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/uri
import workos/config.{type Config}
import workos/types.{
  DecodeError,
  HttpError,
  ManagedUser,
  ManagedUserList,
  type ManagedUser,
  type ManagedUserList,
  type WorkosError,
}

const users_path = "/user_management/users"

pub fn create(
  config: Config,
  email: String,
  password: option.Option(String),
  password_hash: option.Option(String),
  password_hash_type: option.Option(String),
  first_name: option.Option(String),
  last_name: option.Option(String),
  email_verified: option.Option(Bool),
  external_id: option.Option(String),
) -> Result(ManagedUser, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> users_path)
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS users endpoint URL") }),
  )

  let body =
    [#("email", json.string(email))]
    |> append_optional_string_field("password", password)
    |> append_optional_string_field("password_hash", password_hash)
    |> append_optional_string_field("password_hash_type", password_hash_type)
    |> append_optional_string_field("first_name", first_name)
    |> append_optional_string_field("last_name", last_name)
    |> append_optional_bool_field("email_verified", email_verified)
    |> append_optional_string_field("external_id", external_id)
    |> json.object
    |> json.to_string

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

  use _ <- result.try(
    ensure_success_response(
      operation: "create user",
      status: response.status,
      body: response.body,
    ),
  )

  parse_user_json(response.body)
}

pub fn delete_by_id(config: Config, user_id: String) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> users_path <> "/" <> uri.percent_encode(user_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS user endpoint URL") }),
  )

  let req =
    req
    |> request.set_method(http.Delete)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  ensure_success_response(
    operation: "delete user",
    status: response.status,
    body: response.body,
  )
}

pub fn get_by_external_id(
  config: Config,
  external_id: String,
) -> Result(ManagedUser, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> users_path
        <> "/external_id/"
        <> uri.percent_encode(external_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS user by external ID endpoint URL")
    }),
  )

  let req =
    req
    |> request.set_method(http.Get)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "get user by external ID",
      status: response.status,
      body: response.body,
    ),
  )

  parse_user_json(response.body)
}

pub fn get_by_id(config: Config, user_id: String) -> Result(ManagedUser, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> users_path <> "/" <> uri.percent_encode(user_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS user endpoint URL") }),
  )

  let req =
    req
    |> request.set_method(http.Get)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "get user",
      status: response.status,
      body: response.body,
    ),
  )

  parse_user_json(response.body)
}

pub fn list(
  config: Config,
  email: option.Option(String),
  organization_id: option.Option(String),
) -> Result(ManagedUserList, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> users_path <> list_query(email, organization_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS users endpoint URL") }),
  )

  let req =
    req
    |> request.set_method(http.Get)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "list users",
      status: response.status,
      body: response.body,
    ),
  )

  parse_user_list_json(response.body)
}

pub fn update(
  config: Config,
  user_id: String,
  email: option.Option(String),
  first_name: option.Option(String),
  last_name: option.Option(String),
  email_verified: option.Option(Bool),
  password: option.Option(String),
  password_hash: option.Option(String),
  password_hash_type: option.Option(String),
  external_id: option.Option(String),
  locale: option.Option(String),
) -> Result(ManagedUser, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> users_path <> "/" <> uri.percent_encode(user_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS user endpoint URL") }),
  )

  let body =
    []
    |> append_optional_string_field("email", email)
    |> append_optional_string_field("first_name", first_name)
    |> append_optional_string_field("last_name", last_name)
    |> append_optional_bool_field("email_verified", email_verified)
    |> append_optional_string_field("password", password)
    |> append_optional_string_field("password_hash", password_hash)
    |> append_optional_string_field("password_hash_type", password_hash_type)
    |> append_optional_string_field("external_id", external_id)
    |> append_optional_string_field("locale", locale)
    |> json.object
    |> json.to_string

  let req =
    req
    |> request.set_method(http.Put)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "update user",
      status: response.status,
      body: response.body,
    ),
  )

  parse_user_json(response.body)
}

pub fn parse_user_json(body: String) -> Result(ManagedUser, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, user_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS user payload") })
}

pub fn parse_user_list_json(body: String) -> Result(ManagedUserList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, user_list_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS user list payload") })
}

fn user_list_decoder() -> decode.Decoder(ManagedUserList) {
  use data <- decode.field("data", decode.list(user_decoder()))
  use list_metadata <-
    decode.optional_field(
      "list_metadata",
      option.None,
      decode.optional(list_metadata_decoder()),
    )

  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }

  decode.success(ManagedUserList(data: data, before: before, after: after))
}

fn list_metadata_decoder() -> decode.Decoder(#(option.Option(String), option.Option(String))) {
  use before <- decode.optional_field("before", option.None, decode.optional(decode.string))
  use after <- decode.optional_field("after", option.None, decode.optional(decode.string))
  decode.success(#(before, after))
}

fn user_decoder() -> decode.Decoder(ManagedUser) {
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

fn list_query(
  email: option.Option(String),
  organization_id: option.Option(String),
) -> String {
  let params =
    []
    |> append_optional_query("email", email)
    |> append_optional_query("organization_id", organization_id)

  case params {
    [] -> ""
    _ ->
      "?"
        <> string.join(
          params
          |> list.map(fn(param) {
            uri.percent_encode(param.0) <> "=" <> uri.percent_encode(param.1)
          }),
          with: "&",
        )
  }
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

fn append_optional_bool_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(Bool),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, json.bool(value)), ..fields]
    option.None -> fields
  }
}

fn append_optional_query(
  query: List(#(String, String)),
  key: String,
  value: option.Option(String),
) -> List(#(String, String)) {
  case value {
    option.Some(value) -> [#(key, value), ..query]
    option.None -> query
  }
}

fn ensure_success_response(
  operation operation: String,
  status status: Int,
  body body: String,
) -> Result(Nil, WorkosError) {
  case status < 200 || status >= 300 {
    False -> Ok(Nil)
    True ->
      Error(
        HttpError(
          "WorkOS "
            <> operation
            <> " request failed with status "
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
