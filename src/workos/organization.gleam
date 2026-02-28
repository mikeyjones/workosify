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
  DecodeError,
  HttpError,
  ManagedOrganization,
  ManagedOrganizationList,
  OrganizationDomain,
  type CreateOrganization,
  type ManagedOrganization,
  type ManagedOrganizationList,
  type OrganizationDomain,
  type OrganizationDomainInput,
  type UpdateOrganization,
  type WorkosError,
}

const organizations_path = "/organizations"

pub fn create(
  config: Config,
  input: CreateOrganization,
) -> Result(ManagedOrganization, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> organizations_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organizations endpoint URL")
    }),
  )

  let body =
    [#("name", json.string(input.name))]
    |> append_optional_domain_data_field(input.domain_data)
    |> append_optional_string_field("external_id", input.external_id)
    |> append_optional_json_field("metadata", input.metadata)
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
      operation: "create organization",
      status: response.status,
      body: response.body,
    ),
  )

  parse_organization_json(response.body)
}

pub fn delete_by_id(
  config: Config,
  organization_id: String,
) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/"
        <> uri.percent_encode(organization_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization endpoint URL")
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
    operation: "delete organization",
    status: response.status,
    body: response.body,
  )
}

pub fn get_by_external_id(
  config: Config,
  external_id: String,
) -> Result(ManagedOrganization, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/external_id/"
        <> uri.percent_encode(external_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization by external ID endpoint URL")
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
      operation: "get organization by external ID",
      status: response.status,
      body: response.body,
    ),
  )

  parse_organization_json(response.body)
}

pub fn get_by_id(
  config: Config,
  organization_id: String,
) -> Result(ManagedOrganization, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/"
        <> uri.percent_encode(organization_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization endpoint URL")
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
      operation: "get organization",
      status: response.status,
      body: response.body,
    ),
  )

  parse_organization_json(response.body)
}

pub fn list(
  config: Config,
  domains: option.Option(List(String)),
) -> Result(ManagedOrganizationList, WorkosError) {
  use req <- result.try(
    request
    .to(config.api_base_url <> organizations_path <> list_query(domains))
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organizations endpoint URL")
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
      operation: "list organizations",
      status: response.status,
      body: response.body,
    ),
  )

  parse_organization_list_json(response.body)
}

pub fn update(
  config: Config,
  input: UpdateOrganization,
) -> Result(ManagedOrganization, WorkosError) {
  use req <- result.try(
    request
    .to(
      config.api_base_url
        <> organizations_path
        <> "/"
        <> uri.percent_encode(input.organization_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS organization endpoint URL")
    }),
  )

  let body =
    []
    |> append_optional_string_field("name", input.name)
    |> append_optional_domain_data_field(input.domain_data)
    |> append_optional_string_field("stripe_customer_id", input.stripe_customer_id)
    |> append_optional_string_field("external_id", input.external_id)
    |> append_optional_json_field("metadata", input.metadata)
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
      operation: "update organization",
      status: response.status,
      body: response.body,
    ),
  )

  parse_organization_json(response.body)
}

pub fn parse_organization_json(body: String) -> Result(ManagedOrganization, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, organization_decoder())
  |> result.map_error(fn(_) { DecodeError("Unexpected WorkOS organization payload") })
}

pub fn parse_organization_list_json(
  body: String,
) -> Result(ManagedOrganizationList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) { DecodeError("WorkOS response was not valid JSON") }),
  )

  decode.run(dynamic, organization_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS organization list payload")
  })
}

fn organization_list_decoder() -> decode.Decoder(ManagedOrganizationList) {
  use data <- decode.field("data", decode.list(organization_decoder()))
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

  decode.success(ManagedOrganizationList(data: data, before: before, after: after))
}

fn list_metadata_decoder() -> decode.Decoder(#(option.Option(String), option.Option(String))) {
  use before <- decode.optional_field("before", option.None, decode.optional(decode.string))
  use after <- decode.optional_field("after", option.None, decode.optional(decode.string))
  decode.success(#(before, after))
}

fn organization_decoder() -> decode.Decoder(ManagedOrganization) {
  use id <- decode.field("id", decode.string)
  use name <- decode.field("name", decode.string)
  use allow_profiles_outside_organization <-
    decode.optional_field(
      "allow_profiles_outside_organization",
      option.None,
      decode.optional(decode.bool),
    )
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)
  use domains <- decode.optional_field("domains", [], decode.list(domain_decoder()))
  use stripe_customer_id <-
    decode.optional_field(
      "stripe_customer_id",
      option.None,
      decode.optional(decode.string),
    )
  use external_id <-
    decode.optional_field(
      "external_id",
      option.None,
      decode.optional(decode.string),
    )

  decode.success(
    ManagedOrganization(
      id: id,
      name: name,
      allow_profiles_outside_organization: allow_profiles_outside_organization,
      created_at: created_at,
      updated_at: updated_at,
      domains: domains,
      stripe_customer_id: stripe_customer_id,
      external_id: external_id,
    ),
  )
}

fn domain_decoder() -> decode.Decoder(OrganizationDomain) {
  use id <- decode.field("id", decode.string)
  use domain <- decode.field("domain", decode.string)
  use organization_id <-
    decode.optional_field(
      "organization_id",
      option.None,
      decode.optional(decode.string),
    )
  use state <- decode.optional_field("state", option.None, decode.optional(decode.string))
  use verification_strategy <-
    decode.optional_field(
      "verification_strategy",
      option.None,
      decode.optional(decode.string),
    )
  use verification_token <-
    decode.optional_field(
      "verification_token",
      option.None,
      decode.optional(decode.string),
    )

  decode.success(
    OrganizationDomain(
      id: id,
      domain: domain,
      organization_id: organization_id,
      state: state,
      verification_strategy: verification_strategy,
      verification_token: verification_token,
    ),
  )
}

fn list_query(domains: option.Option(List(String))) -> String {
  case domains {
    option.None -> ""
    option.Some([]) -> ""
    option.Some(values) ->
      "?domains="
        <> uri.percent_encode(string.join(values, with: ","))
  }
}

fn append_optional_domain_data_field(
  fields: List(#(String, json.Json)),
  domain_data: option.Option(List(OrganizationDomainInput)),
) -> List(#(String, json.Json)) {
  case domain_data {
    option.None -> fields
    option.Some(values) ->
      [
        #("domain_data", json.array(values, domain_input_json)),
        ..fields
      ]
  }
}

fn domain_input_json(input: OrganizationDomainInput) -> json.Json {
  json.object([
    #("domain", json.string(input.domain)),
    #("state", json.string(input.state)),
  ])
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

fn append_optional_json_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(json.Json),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, value), ..fields]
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
