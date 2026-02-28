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
  Invitation,
  InvitationList,
  type Invitation,
  type InvitationList,
  type WorkosError,
}

const invitations_path = "/user_management/invitations"

pub fn send(
  config: Config,
  email: String,
  organization_id: option.Option(String),
  expires_in_days: option.Option(Int),
  inviter_user_id: option.Option(String),
  role_slug: option.Option(String),
  locale: option.Option(String),
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> invitations_path)
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitations endpoint URL") }),
  )

  let body =
    [
      #("email", json.string(email)),
    ]
    |> append_optional_string_field("organization_id", organization_id)
    |> append_optional_int_field("expires_in_days", expires_in_days)
    |> append_optional_string_field("inviter_user_id", inviter_user_id)
    |> append_optional_string_field("role_slug", role_slug)
    |> append_optional_string_field("locale", locale)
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
      operation: "send invitation",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn get_by_id(
  config: Config,
  invitation_id: String,
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> invitations_path <> "/" <> uri.percent_encode(invitation_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitation endpoint URL") }),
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
      operation: "get invitation",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn find_by_token(
  config: Config,
  invitation_token: String,
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> invitations_path
        <> "/by_token/"
        <> uri.percent_encode(invitation_token),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS invitation by-token endpoint URL")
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
      operation: "find invitation by token",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn list(
  config: Config,
  email: option.Option(String),
  organization_id: option.Option(String),
) -> Result(InvitationList, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> invitations_path <> list_query(email, organization_id))
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitations endpoint URL") }),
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
      operation: "list invitations",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_list_json(response.body)
}

pub fn accept(
  config: Config,
  invitation_id: String,
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> invitations_path
        <> "/"
        <> uri.percent_encode(invitation_id)
        <> "/accept",
    )
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitation accept endpoint URL") }),
  )

  let req =
    req
    |> request.set_method(http.Post)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "accept invitation",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn resend(
  config: Config,
  invitation_id: String,
  locale: option.Option(String),
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> invitations_path
        <> "/"
        <> uri.percent_encode(invitation_id)
        <> "/resend",
    )
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitation resend endpoint URL") }),
  )

  let body =
    []
    |> append_optional_string_field("locale", locale)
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
      operation: "resend invitation",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn revoke(
  config: Config,
  invitation_id: String,
) -> Result(Invitation, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> invitations_path
        <> "/"
        <> uri.percent_encode(invitation_id)
        <> "/revoke",
    )
    |> result.map_error(fn(_) { HttpError("Invalid WorkOS invitation revoke endpoint URL") }),
  )

  let req =
    req
    |> request.set_method(http.Post)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(
    ensure_success_response(
      operation: "revoke invitation",
      status: response.status,
      body: response.body,
    ),
  )

  parse_invitation_json(response.body)
}

pub fn parse_invitation_json(body: String) -> Result(Invitation, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, invitation_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS invitation payload") })
}

pub fn parse_invitation_list_json(body: String) -> Result(InvitationList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, invitation_list_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS invitation list payload") })
}

fn invitation_list_decoder() -> decode.Decoder(InvitationList) {
  use data <- decode.field("data", decode.list(invitation_decoder()))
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

  decode.success(InvitationList(data: data, before: before, after: after))
}

fn list_metadata_decoder() -> decode.Decoder(#(option.Option(String), option.Option(String))) {
  use before <- decode.optional_field("before", option.None, decode.optional(decode.string))
  use after <- decode.optional_field("after", option.None, decode.optional(decode.string))
  decode.success(#(before, after))
}

fn invitation_decoder() -> decode.Decoder(Invitation) {
  use id <- decode.field("id", decode.string)
  use email <- decode.field("email", decode.string)
  use state <- decode.field("state", decode.string)
  use accepted_at <-
    decode.optional_field(
      "accepted_at",
      option.None,
      decode.optional(decode.string),
    )
  use revoked_at <-
    decode.optional_field(
      "revoked_at",
      option.None,
      decode.optional(decode.string),
    )
  use expires_at <- decode.field("expires_at", decode.string)
  use token <- decode.field("token", decode.string)
  use accept_invitation_url <- decode.field("accept_invitation_url", decode.string)
  use organization_id <-
    decode.optional_field(
      "organization_id",
      option.None,
      decode.optional(decode.string),
    )
  use inviter_user_id <-
    decode.optional_field(
      "inviter_user_id",
      option.None,
      decode.optional(decode.string),
    )
  use accepted_user_id <-
    decode.optional_field(
      "accepted_user_id",
      option.None,
      decode.optional(decode.string),
    )
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)

  decode.success(
    Invitation(
      id: id,
      email: email,
      state: state,
      accepted_at: accepted_at,
      revoked_at: revoked_at,
      expires_at: expires_at,
      token: token,
      accept_invitation_url: accept_invitation_url,
      organization_id: organization_id,
      inviter_user_id: inviter_user_id,
      accepted_user_id: accepted_user_id,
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

fn append_optional_int_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(Int),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, json.int(value)), ..fields]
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
