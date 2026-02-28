import gleam/dynamic/decode as decode
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/option
import gleam/result
import gleam/string
import gleam/uri
import workos/config.{type Config}
import workos/types.{
  ApiKey,
  ApiKeyList,
  ApiKeyOwner,
  DecodeError,
  HttpError,
  type ApiKey,
  type ApiKeyList,
  type ApiKeyOwner,
  type CreateApiKeyForOrganization,
  type WorkosError,
}

const api_keys_path = "/api_keys"
const organizations_path = "/organizations"

pub fn create_for_organization(
  config: Config,
  input: CreateApiKeyForOrganization,
) -> Result(ApiKey, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/"
        <> uri.percent_encode(input.organization_id)
        <> api_keys_path,
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS create API key endpoint URL")
    }),
  )

  let body =
    [#("name", json.string(input.name))]
    |> append_optional_permissions_field(input.permissions)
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
      operation: "create API key",
      status: response.status,
      body: response.body,
    ),
  )

  parse_api_key_json(response.body)
}

pub fn list_for_organization(
  config: Config,
  organization_id: String,
) -> Result(ApiKeyList, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/"
        <> uri.percent_encode(organization_id)
        <> api_keys_path,
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS list API keys endpoint URL")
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
      operation: "list API keys",
      status: response.status,
      body: response.body,
    ),
  )

  parse_api_key_list_json(response.body)
}

pub fn delete_by_id(
  config: Config,
  api_key_id: String,
) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> api_keys_path <> "/" <> uri.percent_encode(api_key_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS delete API key endpoint URL") }),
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
    operation: "delete API key",
    status: response.status,
    body: response.body,
  )
}

pub fn validate(
  config: Config,
  value: String,
) -> Result(option.Option(ApiKey), WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> api_keys_path <> "/validations")
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS API key validation endpoint URL")
    }),
  )

  let body = json.object([#("value", json.string(value))]) |> json.to_string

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
      operation: "validate API key",
      status: response.status,
      body: response.body,
    ),
  )

  parse_api_key_validation_json(response.body)
}

pub fn parse_api_key_json(body: String) -> Result(ApiKey, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, api_key_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS API key payload") })
}

pub fn parse_api_key_list_json(body: String) -> Result(ApiKeyList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, api_key_list_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS API key list payload") })
}

pub fn parse_api_key_validation_json(
  body: String,
) -> Result(option.Option(ApiKey), WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, api_key_validation_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS API key validation payload")
  })
}

fn api_key_validation_decoder() -> decode.Decoder(option.Option(ApiKey)) {
  use api_key <- decode.field("api_key", decode.optional(api_key_decoder()))
  decode.success(api_key)
}

fn api_key_list_decoder() -> decode.Decoder(ApiKeyList) {
  use data <- decode.field("data", decode.list(api_key_decoder()))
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

  decode.success(ApiKeyList(data: data, before: before, after: after))
}

fn list_metadata_decoder() -> decode.Decoder(#(option.Option(String), option.Option(String))) {
  use before <- decode.optional_field("before", option.None, decode.optional(decode.string))
  use after <- decode.optional_field("after", option.None, decode.optional(decode.string))
  decode.success(#(before, after))
}

fn api_key_decoder() -> decode.Decoder(ApiKey) {
  use id <- decode.field("id", decode.string)
  use owner <- decode.field("owner", api_key_owner_decoder())
  use name <- decode.field("name", decode.string)
  use value <- decode.optional_field("value", option.None, decode.optional(decode.string))
  use obfuscated_value <- decode.field("obfuscated_value", decode.string)
  use permissions <- decode.optional_field("permissions", [], decode.list(decode.string))
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)
  use last_used_at <-
    decode.optional_field(
      "last_used_at",
      option.None,
      decode.optional(decode.string),
    )

  decode.success(
    ApiKey(
      id: id,
      owner: owner,
      name: name,
      value: value,
      obfuscated_value: obfuscated_value,
      permissions: permissions,
      created_at: created_at,
      updated_at: updated_at,
      last_used_at: last_used_at,
    ),
  )
}

fn api_key_owner_decoder() -> decode.Decoder(ApiKeyOwner) {
  use owner_type <- decode.field("type", decode.string)
  use id <- decode.field("id", decode.string)
  decode.success(ApiKeyOwner(owner_type: owner_type, id: id))
}

fn append_optional_permissions_field(
  fields: List(#(String, json.Json)),
  permissions: option.Option(List(String)),
) -> List(#(String, json.Json)) {
  case permissions {
    option.Some(permissions) ->
      [
        #("permissions", json.array(permissions, fn(permission) { json.string(permission) })),
        ..fields
      ]
    option.None -> fields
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
