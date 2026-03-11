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
  type OrganizationMembership, type WorkosError, DecodeError, HttpError,
  OrganizationMembership,
}

const organization_memberships_path = "/user_management/organization_memberships"

pub fn list_for_user(
  config: Config,
  user_id: String,
) -> Result(List(OrganizationMembership), WorkosError) {
  list_with_query(config, "user_id", user_id)
}

pub fn list_for_organization(
  config: Config,
  organization_id: String,
) -> Result(List(OrganizationMembership), WorkosError) {
  list_with_query(config, "organization_id", organization_id)
}

fn list_with_query(
  config: Config,
  key: String,
  value: String,
) -> Result(List(OrganizationMembership), WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organization_memberships_path
      <> "?"
      <> key
      <> "="
      <> uri.percent_encode(value),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization memberships endpoint URL")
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
    operation: "list organization memberships",
    status: response.status,
    body: response.body,
  ))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, organization_memberships_response_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS organization memberships payload")
  })
}

pub fn create(
  config: Config,
  user_id: String,
  organization_id: String,
  role_slug: option.Option(String),
) -> Result(OrganizationMembership, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> organization_memberships_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization memberships endpoint URL")
    }),
  )

  let body =
    [
      #("user_id", json.string(user_id)),
      #("organization_id", json.string(organization_id)),
    ]
    |> append_optional_string_field("role_slug", role_slug)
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
    operation: "create organization membership",
    status: response.status,
    body: response.body,
  ))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, organization_membership_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS organization membership payload")
  })
}

pub fn get_by_id(
  config: Config,
  membership_id: String,
) -> Result(OrganizationMembership, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organization_memberships_path
      <> "/"
      <> uri.percent_encode(membership_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization membership endpoint URL")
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
    operation: "get organization membership",
    status: response.status,
    body: response.body,
  ))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, organization_membership_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS organization membership payload")
  })
}

pub fn update_role(
  config: Config,
  membership_id: String,
  role_slug: String,
) -> Result(OrganizationMembership, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> organization_memberships_path
      <> "/"
      <> uri.percent_encode(membership_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization membership endpoint URL")
    }),
  )

  let req =
    req
    |> request.set_method(http.Put)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(
      json.object([#("role_slug", json.string(role_slug))]) |> json.to_string,
    )

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(
    operation: "update organization membership",
    status: response.status,
    body: response.body,
  ))

  use dynamic <- result.try(
    json.parse(response.body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, organization_membership_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS organization membership payload")
  })
}

fn organization_memberships_response_decoder() -> decode.Decoder(
  List(OrganizationMembership),
) {
  use memberships <- decode.field(
    "data",
    decode.list(organization_membership_decoder()),
  )
  decode.success(memberships)
}

fn organization_membership_decoder() -> decode.Decoder(OrganizationMembership) {
  use id <- decode.field("id", decode.string)
  use user_id <- decode.field("user_id", decode.string)
  use organization_id <- decode.field("organization_id", decode.string)
  use organization_name <- decode.optional_field(
    "organization_name",
    option.None,
    decode.optional(decode.string),
  )
  use role <- decode.optional_field(
    "role",
    option.None,
    decode.optional(role_decoder()),
  )
  use roles <- decode.optional_field("roles", [], decode.list(role_decoder()))
  use status <- decode.field("status", decode.string)

  decode.success(OrganizationMembership(
    id: id,
    user_id: user_id,
    organization_id: organization_id,
    organization_name: organization_name,
    role: role,
    roles: roles,
    status: status,
  ))
}

fn role_decoder() -> decode.Decoder(String) {
  use slug <- decode.field("slug", decode.string)
  decode.success(slug)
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
