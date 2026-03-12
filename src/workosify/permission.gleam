import gleam/dynamic/decode
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/option
import gleam/result
import gleam/string
import gleam/uri
import workosify/config.{type Config}
import workosify/types.{
  type CreatePermission, type Permission, type PermissionList,
  type UpdatePermission, type WorkosError, DecodeError, HttpError, Permission,
  PermissionList,
}

const permissions_path = "/authorization/permissions"

pub fn list(config: Config) -> Result(PermissionList, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> permissions_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS permissions endpoint URL")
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

  use _ <- result.try(ensure_success_response(
    operation: "list permissions",
    status: response.status,
    body: response.body,
  ))

  parse_permission_list_json(response.body)
}

pub fn get_by_slug(
  config: Config,
  slug: String,
) -> Result(Permission, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url <> permissions_path <> "/" <> uri.percent_encode(slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS permission endpoint URL")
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

  use _ <- result.try(ensure_success_response(
    operation: "get permission",
    status: response.status,
    body: response.body,
  ))

  parse_permission_json(response.body)
}

pub fn create(
  config: Config,
  input: CreatePermission,
) -> Result(Permission, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> permissions_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS permissions endpoint URL")
    }),
  )

  let body =
    [#("slug", json.string(input.slug)), #("name", json.string(input.name))]
    |> append_optional_string_field("description", input.description)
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

  use _ <- result.try(ensure_success_response(
    operation: "create permission",
    status: response.status,
    body: response.body,
  ))

  parse_permission_json(response.body)
}

pub fn update(
  config: Config,
  slug: String,
  input: UpdatePermission,
) -> Result(Permission, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url <> permissions_path <> "/" <> uri.percent_encode(slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS permission endpoint URL")
    }),
  )

  let body =
    []
    |> append_optional_string_field("name", input.name)
    |> append_optional_string_field("description", input.description)
    |> json.object
    |> json.to_string

  let req =
    req
    |> request.set_method(http.Patch)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(
    operation: "update permission",
    status: response.status,
    body: response.body,
  ))

  parse_permission_json(response.body)
}

pub fn delete(config: Config, slug: String) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url <> permissions_path <> "/" <> uri.percent_encode(slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS permission endpoint URL")
    }),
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
    operation: "delete permission",
    status: response.status,
    body: response.body,
  )
}

pub fn parse_permission_json(body: String) -> Result(Permission, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, permission_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS permission payload")
  })
}

pub fn parse_permission_list_json(
  body: String,
) -> Result(PermissionList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, permission_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS permission list payload")
  })
}

fn permission_list_decoder() -> decode.Decoder(PermissionList) {
  use data <- decode.field("data", decode.list(permission_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )
  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }
  decode.success(PermissionList(data: data, before: before, after: after))
}

fn list_metadata_decoder() -> decode.Decoder(
  #(option.Option(String), option.Option(String)),
) {
  use before <- decode.optional_field(
    "before",
    option.None,
    decode.optional(decode.string),
  )
  use after <- decode.optional_field(
    "after",
    option.None,
    decode.optional(decode.string),
  )
  decode.success(#(before, after))
}

fn permission_decoder() -> decode.Decoder(Permission) {
  use id <- decode.field("id", decode.string)
  use slug <- decode.field("slug", decode.string)
  use name <- decode.field("name", decode.string)
  use description <- decode.optional_field(
    "description",
    option.None,
    decode.optional(decode.string),
  )
  use system <- decode.field("system", decode.bool)
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)
  decode.success(Permission(
    id: id,
    slug: slug,
    name: name,
    description: description,
    system: system,
    created_at: created_at,
    updated_at: updated_at,
  ))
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

fn ensure_success_response(
  operation operation: String,
  status status: Int,
  body body: String,
) -> Result(Nil, WorkosError) {
  case status < 200 || status >= 300 {
    False -> Ok(Nil)
    True ->
      Error(HttpError(
        "WorkOS "
        <> operation
        <> " request failed with status "
        <> int.to_string(status)
        <> ": "
        <> decode_error_detail(body),
      ))
  }
}

fn decode_error_detail(body: String) -> String {
  case json.parse(body, error_response_decoder()) {
    Ok(detail) -> detail
    Error(_) -> string.slice(body, at_index: 0, length: 300)
  }
}

fn error_response_decoder() -> decode.Decoder(String) {
  use error <- decode.optional_field(
    "error",
    option.None,
    decode.optional(decode.string),
  )
  use description <- decode.optional_field(
    "error_description",
    option.None,
    decode.optional(decode.string),
  )
  use message <- decode.optional_field(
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
