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
  type CreateRole, type Role, type RoleList, type UpdateRole, type WorkosError,
  DecodeError, HttpError, Role, RoleList,
}

const environment_roles_path = "/authorization/roles"

const organizations_path = "/authorization/organizations"

pub fn list_environment(config: Config) -> Result(RoleList, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> environment_roles_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment roles endpoint URL")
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
    operation: "list environment roles",
    status: response.status,
    body: response.body,
  ))

  parse_role_list_json(response.body)
}

pub fn get_environment_by_slug(
  config: Config,
  role_slug: String,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> environment_roles_path
      <> "/"
      <> uri.percent_encode(role_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment role endpoint URL")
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
    operation: "get environment role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn create_environment(
  config: Config,
  input: CreateRole,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> environment_roles_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment roles endpoint URL")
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
    operation: "create environment role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn update_environment(
  config: Config,
  role_slug: String,
  input: UpdateRole,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> environment_roles_path
      <> "/"
      <> uri.percent_encode(role_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment role endpoint URL")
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
    operation: "update environment role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn set_environment_permissions(
  config: Config,
  role_slug: String,
  permissions: List(String),
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> environment_roles_path
      <> "/"
      <> uri.percent_encode(role_slug)
      <> "/permissions",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment role permissions endpoint URL")
    }),
  )

  let body =
    json.object([#("permissions", json.array(permissions, json.string))])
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

  use _ <- result.try(ensure_success_response(
    operation: "set environment role permissions",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn add_environment_permission(
  config: Config,
  role_slug: String,
  permission_slug: String,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> environment_roles_path
      <> "/"
      <> uri.percent_encode(role_slug)
      <> "/permissions",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS environment role permissions endpoint URL")
    }),
  )

  let body =
    json.object([#("slug", json.string(permission_slug))]) |> json.to_string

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
    operation: "add environment role permission",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn list_organization(
  config: Config,
  organization_id: String,
) -> Result(RoleList, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization roles endpoint URL")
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
    operation: "list organization roles",
    status: response.status,
    body: response.body,
  ))

  parse_role_list_json(response.body)
}

pub fn get_organization_by_slug(
  config: Config,
  organization_id: String,
  role_slug: String,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role endpoint URL")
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
    operation: "get organization role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn create_organization(
  config: Config,
  organization_id: String,
  input: CreateRole,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization roles endpoint URL")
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
    operation: "create organization role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn update_organization(
  config: Config,
  organization_id: String,
  role_slug: String,
  input: UpdateRole,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role endpoint URL")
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
    operation: "update organization role",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn delete_organization(
  config: Config,
  organization_id: String,
  role_slug: String,
) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role endpoint URL")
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
    operation: "delete organization role",
    status: response.status,
    body: response.body,
  )
}

pub fn set_organization_permissions(
  config: Config,
  organization_id: String,
  role_slug: String,
  permissions: List(String),
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug)
      <> "/permissions",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role permissions endpoint URL")
    }),
  )

  let body =
    json.object([#("permissions", json.array(permissions, json.string))])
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

  use _ <- result.try(ensure_success_response(
    operation: "set organization role permissions",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn add_organization_permission(
  config: Config,
  organization_id: String,
  role_slug: String,
  permission_slug: String,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug)
      <> "/permissions",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role permissions endpoint URL")
    }),
  )

  let body =
    json.object([#("slug", json.string(permission_slug))]) |> json.to_string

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
    operation: "add organization role permission",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn remove_organization_permission(
  config: Config,
  organization_id: String,
  role_slug: String,
  permission_slug: String,
) -> Result(Role, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organizations_path
      <> "/"
      <> uri.percent_encode(organization_id)
      <> "/roles/"
      <> uri.percent_encode(role_slug)
      <> "/permissions/"
      <> uri.percent_encode(permission_slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization role permission endpoint URL")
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

  use _ <- result.try(ensure_success_response(
    operation: "remove organization role permission",
    status: response.status,
    body: response.body,
  ))

  parse_role_json(response.body)
}

pub fn parse_role_json(body: String) -> Result(Role, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, role_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS role payload") })
}

pub fn parse_role_list_json(body: String) -> Result(RoleList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, role_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS role list payload")
  })
}

fn role_list_decoder() -> decode.Decoder(RoleList) {
  use data <- decode.field("data", decode.list(role_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )
  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }
  decode.success(RoleList(data: data, before: before, after: after))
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

fn role_decoder() -> decode.Decoder(Role) {
  use id <- decode.field("id", decode.string)
  use slug <- decode.field("slug", decode.string)
  use name <- decode.field("name", decode.string)
  use description <- decode.optional_field(
    "description",
    option.None,
    decode.optional(decode.string),
  )
  use role_type <- decode.field("type", decode.string)
  use permissions <- decode.optional_field(
    "permissions",
    [],
    decode.list(decode.string),
  )
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)
  decode.success(Role(
    id: id,
    slug: slug,
    name: name,
    description: description,
    role_type: role_type,
    permissions: permissions,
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
