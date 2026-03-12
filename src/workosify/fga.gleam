import gleam/dict
import gleam/dynamic/decode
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
import workosify/config.{type Config}
import workosify/types.{
  type BatchWriteFgaResources, type CheckFgaInput, type CheckFgaWarrant,
  type CreateFgaResource, type FgaCheckResult, type FgaQueryResult,
  type FgaQueryResultList, type FgaResource, type FgaResourceList,
  type FgaSubject, type FgaWarrant, type FgaWarrantList, type QueryFgaInput,
  type UpdateFgaResource, type WorkosError, type WriteFgaWarrant, DecodeError,
  FgaCheckResult, FgaQueryResult, FgaQueryResultList, FgaResource,
  FgaResourceList, FgaSubject, FgaWarrant, FgaWarrantList, HttpError,
}

const resources_path = "/fga/v1/resources"

const warrants_path = "/fga/v1/warrants"

const check_path = "/fga/v1/check"

const query_path = "/fga/v1/query"

pub fn create_resource(
  config: Config,
  input: CreateFgaResource,
) -> Result(FgaResource, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> resources_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resources endpoint URL")
    }),
  )
  let body =
    serialize_resource_with_meta(input.resource)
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
    operation: "create FGA resource",
    status: response.status,
    body: response.body,
  ))
  parse_fga_resource_json(response.body)
}

pub fn get_resource(
  config: Config,
  resource_type: String,
  resource_id: String,
) -> Result(FgaResource, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> resources_path
      <> "/"
      <> uri.percent_encode(resource_type)
      <> "/"
      <> uri.percent_encode(resource_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resource endpoint URL")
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
    operation: "get FGA resource",
    status: response.status,
    body: response.body,
  ))
  parse_fga_resource_json(response.body)
}

pub fn list_resources(
  config: Config,
  resource_type: option.Option(String),
  search: option.Option(String),
  limit: option.Option(Int),
  after: option.Option(String),
) -> Result(FgaResourceList, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> resources_path
      <> list_resources_query(resource_type, search, limit, after),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resources endpoint URL")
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
    operation: "list FGA resources",
    status: response.status,
    body: response.body,
  ))
  parse_fga_resource_list_json(response.body)
}

pub fn update_resource(
  config: Config,
  input: UpdateFgaResource,
) -> Result(FgaResource, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> resources_path
      <> "/"
      <> uri.percent_encode(input.resource.resource_type)
      <> "/"
      <> uri.percent_encode(input.resource.resource_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resource endpoint URL")
    }),
  )
  let body = json.object([#("meta", input.meta)]) |> json.to_string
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
    operation: "update FGA resource",
    status: response.status,
    body: response.body,
  ))
  parse_fga_resource_json(response.body)
}

pub fn delete_resource(
  config: Config,
  resource_type: String,
  resource_id: String,
) -> Result(Nil, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> resources_path
      <> "/"
      <> uri.percent_encode(resource_type)
      <> "/"
      <> uri.percent_encode(resource_id),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resource endpoint URL")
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
    operation: "delete FGA resource",
    status: response.status,
    body: response.body,
  )
}

pub fn batch_write_resources(
  config: Config,
  input: BatchWriteFgaResources,
) -> Result(List(FgaResource), WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> resources_path <> "/batch")
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA resource batch endpoint URL")
    }),
  )
  let body =
    json.object([
      #("op", json.string(input.op)),
      #(
        "resources",
        json.array(input.resources, fn(resource) {
          json.object(serialize_resource_with_meta(resource))
        }),
      ),
    ])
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
    operation: "batch write FGA resources",
    status: response.status,
    body: response.body,
  ))
  parse_fga_resource_data_list_json(response.body)
}

pub fn write_warrant(
  config: Config,
  input: WriteFgaWarrant,
) -> Result(String, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> warrants_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA warrants endpoint URL")
    }),
  )
  let body = json.object(serialize_warrant_input(input)) |> json.to_string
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
    operation: "write FGA warrant",
    status: response.status,
    body: response.body,
  ))
  parse_warrant_token_json(response.body)
}

pub fn batch_write_warrants(
  config: Config,
  inputs: List(WriteFgaWarrant),
) -> Result(String, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> warrants_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA warrants endpoint URL")
    }),
  )
  let body =
    json.array(inputs, fn(input) { json.object(serialize_warrant_input(input)) })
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
    operation: "batch write FGA warrants",
    status: response.status,
    body: response.body,
  ))
  parse_warrant_token_json(response.body)
}

pub fn list_warrants(
  config: Config,
  resource_type: option.Option(String),
  resource_id: option.Option(String),
  relation: option.Option(String),
  subject_type: option.Option(String),
  subject_id: option.Option(String),
  subject_relation: option.Option(String),
  limit: option.Option(Int),
  after: option.Option(String),
) -> Result(FgaWarrantList, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> warrants_path
      <> list_warrants_query(
        resource_type: resource_type,
        resource_id: resource_id,
        relation: relation,
        subject_type: subject_type,
        subject_id: subject_id,
        subject_relation: subject_relation,
        limit: limit,
        after: after,
      ),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA warrants endpoint URL")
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
    operation: "list FGA warrants",
    status: response.status,
    body: response.body,
  ))
  parse_fga_warrant_list_json(response.body)
}

pub fn check(
  config: Config,
  input: CheckFgaInput,
) -> Result(FgaCheckResult, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> check_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA check endpoint URL")
    }),
  )
  let body = json.object(serialize_check_input(input)) |> json.to_string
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
    operation: "FGA check",
    status: response.status,
    body: response.body,
  ))
  parse_fga_check_json(response.body)
}

pub fn check_batch(
  config: Config,
  checks: List(CheckFgaWarrant),
  debug: option.Option(Bool),
) -> Result(List(FgaCheckResult), WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> check_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA check endpoint URL")
    }),
  )
  let body =
    json.object([
      #("op", json.string("batch")),
      #(
        "checks",
        json.array(checks, fn(check) {
          json.object(serialize_check_warrant(check))
        }),
      ),
      ..optional_bool_field("debug", debug)
    ])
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
    operation: "FGA check batch",
    status: response.status,
    body: response.body,
  ))
  parse_fga_check_list_json(response.body)
}

pub fn query(
  config: Config,
  input: QueryFgaInput,
) -> Result(FgaQueryResultList, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> query_path <> query_input_query(input))
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS FGA query endpoint URL")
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
    operation: "FGA query",
    status: response.status,
    body: response.body,
  ))
  parse_fga_query_result_list_json(response.body)
}

pub fn parse_fga_resource_json(body: String) -> Result(FgaResource, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, fga_resource_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA resource payload")
  })
}

pub fn parse_fga_resource_list_json(
  body: String,
) -> Result(FgaResourceList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, fga_resource_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA resource list payload")
  })
}

pub fn parse_fga_warrant_list_json(
  body: String,
) -> Result(FgaWarrantList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, fga_warrant_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA warrant list payload")
  })
}

pub fn parse_fga_check_json(body: String) -> Result(FgaCheckResult, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, fga_check_result_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA check payload")
  })
}

pub fn parse_fga_check_list_json(
  body: String,
) -> Result(List(FgaCheckResult), WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, decode.list(fga_check_result_decoder()))
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA check list payload")
  })
}

pub fn parse_fga_query_result_list_json(
  body: String,
) -> Result(FgaQueryResultList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  decode.run(dynamic, fga_query_result_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA query payload")
  })
}

fn parse_fga_resource_data_list_json(
  body: String,
) -> Result(List(FgaResource), WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  let decoder = {
    use data <- decode.field("data", decode.list(fga_resource_decoder()))
    decode.success(data)
  }
  decode.run(dynamic, decoder)
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA resource batch payload")
  })
}

fn parse_warrant_token_json(body: String) -> Result(String, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )
  let decoder = {
    use warrant_token <- decode.field("warrant_token", decode.string)
    decode.success(warrant_token)
  }
  decode.run(dynamic, decoder)
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS FGA warrant token payload")
  })
}

fn fga_resource_list_decoder() -> decode.Decoder(FgaResourceList) {
  use data <- decode.field("data", decode.list(fga_resource_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )
  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }
  decode.success(FgaResourceList(data: data, before: before, after: after))
}

fn fga_resource_decoder() -> decode.Decoder(FgaResource) {
  use resource_type <- decode.field("resource_type", decode.string)
  use resource_id <- decode.field("resource_id", decode.string)
  use meta <- decode.optional_field(
    "meta",
    option.None,
    decode.optional(decode.dict(decode.string, decode.string)),
  )
  let meta =
    option.map(meta, fn(m) {
      json.object(
        dict.to_list(m) |> list.map(fn(pair) { #(pair.0, json.string(pair.1)) }),
      )
    })
  decode.success(FgaResource(
    resource_type: resource_type,
    resource_id: resource_id,
    meta: meta,
  ))
}

fn fga_subject_decoder() -> decode.Decoder(FgaSubject) {
  use resource_type <- decode.field("resource_type", decode.string)
  use resource_id <- decode.field("resource_id", decode.string)
  use relation <- decode.optional_field(
    "relation",
    option.None,
    decode.optional(decode.string),
  )
  decode.success(FgaSubject(
    resource_type: resource_type,
    resource_id: resource_id,
    relation: relation,
  ))
}

fn fga_warrant_decoder() -> decode.Decoder(FgaWarrant) {
  use resource_type <- decode.field("resource_type", decode.string)
  use resource_id <- decode.field("resource_id", decode.string)
  use relation <- decode.field("relation", decode.string)
  use subject <- decode.field("subject", fga_subject_decoder())
  use policy <- decode.optional_field(
    "policy",
    option.None,
    decode.optional(decode.string),
  )
  decode.success(FgaWarrant(
    resource_type: resource_type,
    resource_id: resource_id,
    relation: relation,
    subject: subject,
    policy: policy,
  ))
}

fn fga_warrant_list_decoder() -> decode.Decoder(FgaWarrantList) {
  use data <- decode.field("data", decode.list(fga_warrant_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )
  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }
  decode.success(FgaWarrantList(data: data, before: before, after: after))
}

fn fga_check_result_decoder() -> decode.Decoder(FgaCheckResult) {
  use result <- decode.field("result", decode.string)
  use is_implicit <- decode.field("is_implicit", decode.bool)
  use warrant_token <- decode.field("warrant_token", decode.string)
  decode.success(FgaCheckResult(
    result: result,
    is_implicit: is_implicit,
    warrant_token: warrant_token,
  ))
}

fn fga_query_result_decoder() -> decode.Decoder(FgaQueryResult) {
  use resource_type <- decode.field("resource_type", decode.string)
  use resource_id <- decode.field("resource_id", decode.string)
  use relation <- decode.field("relation", decode.string)
  use warrant <- decode.field("warrant", fga_warrant_decoder())
  use is_implicit <- decode.field("is_implicit", decode.bool)
  use meta <- decode.optional_field(
    "meta",
    option.None,
    decode.optional(decode.dict(decode.string, decode.string)),
  )
  let meta =
    option.map(meta, fn(m) {
      json.object(
        dict.to_list(m) |> list.map(fn(pair) { #(pair.0, json.string(pair.1)) }),
      )
    })
  decode.success(FgaQueryResult(
    resource_type: resource_type,
    resource_id: resource_id,
    relation: relation,
    warrant: warrant,
    is_implicit: is_implicit,
    meta: meta,
  ))
}

fn fga_query_result_list_decoder() -> decode.Decoder(FgaQueryResultList) {
  use data <- decode.field("data", decode.list(fga_query_result_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )
  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }
  decode.success(FgaQueryResultList(data: data, before: before, after: after))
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

fn serialize_subject(subject: FgaSubject) -> List(#(String, json.Json)) {
  [
    #("resource_type", json.string(subject.resource_type)),
    #("resource_id", json.string(subject.resource_id)),
  ]
  |> append_optional_string_field("relation", subject.relation)
}

fn serialize_resource_with_meta(
  resource: FgaResource,
) -> List(#(String, json.Json)) {
  [
    #("resource_type", json.string(resource.resource_type)),
    #("resource_id", json.string(resource.resource_id)),
  ]
  |> append_optional_json_field("meta", resource.meta)
}

fn serialize_warrant_input(input: WriteFgaWarrant) -> List(#(String, json.Json)) {
  [
    #("resource_type", json.string(input.resource.resource_type)),
    #("resource_id", json.string(input.resource.resource_id)),
    #("relation", json.string(input.relation)),
    #("subject", json.object(serialize_subject(input.subject))),
  ]
  |> append_optional_string_field("op", input.op)
  |> append_optional_string_field("policy", input.policy)
}

fn serialize_check_warrant(check: CheckFgaWarrant) -> List(#(String, json.Json)) {
  [
    #("resource_type", json.string(check.resource.resource_type)),
    #("resource_id", json.string(check.resource.resource_id)),
    #("relation", json.string(check.relation)),
    #("subject", json.object(serialize_subject(check.subject))),
  ]
  |> append_optional_json_field("context", check.context)
}

fn serialize_check_input(input: CheckFgaInput) -> List(#(String, json.Json)) {
  [
    #(
      "checks",
      json.array(input.checks, fn(check) {
        json.object(serialize_check_warrant(check))
      }),
    ),
  ]
  |> append_optional_string_field("op", input.op)
  |> append_optional_bool_field("debug", input.debug)
}

fn list_resources_query(
  resource_type: option.Option(String),
  search: option.Option(String),
  limit: option.Option(Int),
  after: option.Option(String),
) -> String {
  let params =
    []
    |> append_optional_query("resource_type", resource_type)
    |> append_optional_query("search", search)
    |> append_optional_query_int("limit", limit)
    |> append_optional_query("after", after)
  query_string(params)
}

fn list_warrants_query(
  resource_type resource_type: option.Option(String),
  resource_id resource_id: option.Option(String),
  relation relation: option.Option(String),
  subject_type subject_type: option.Option(String),
  subject_id subject_id: option.Option(String),
  subject_relation subject_relation: option.Option(String),
  limit limit: option.Option(Int),
  after after: option.Option(String),
) -> String {
  let params =
    []
    |> append_optional_query("resource_type", resource_type)
    |> append_optional_query("resource_id", resource_id)
    |> append_optional_query("relation", relation)
    |> append_optional_query("subject_type", subject_type)
    |> append_optional_query("subject_id", subject_id)
    |> append_optional_query("subject_relation", subject_relation)
    |> append_optional_query_int("limit", limit)
    |> append_optional_query("after", after)
  query_string(params)
}

fn query_input_query(input: QueryFgaInput) -> String {
  let context = case input.context {
    option.Some(context) -> option.Some(json.to_string(context))
    option.None -> option.None
  }
  let params =
    []
    |> append_query("q", input.q)
    |> append_optional_query("context", context)
    |> append_optional_query_int("limit", input.limit)
    |> append_optional_query("after", input.after)
  query_string(params)
}

fn query_string(params: List(#(String, String))) -> String {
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

fn append_query(
  query: List(#(String, String)),
  key: String,
  value: String,
) -> List(#(String, String)) {
  [#(key, value), ..query]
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

fn append_optional_query_int(
  query: List(#(String, String)),
  key: String,
  value: option.Option(Int),
) -> List(#(String, String)) {
  case value {
    option.Some(value) -> [#(key, int.to_string(value)), ..query]
    option.None -> query
  }
}

fn optional_string_field(
  key: String,
  value: option.Option(String),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, json.string(value))]
    option.None -> []
  }
}

fn append_optional_string_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(String),
) -> List(#(String, json.Json)) {
  list.append(fields, optional_string_field(key, value))
}

fn optional_json_field(
  key: String,
  value: option.Option(json.Json),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, value)]
    option.None -> []
  }
}

fn append_optional_json_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(json.Json),
) -> List(#(String, json.Json)) {
  list.append(fields, optional_json_field(key, value))
}

fn optional_bool_field(
  key: String,
  value: option.Option(Bool),
) -> List(#(String, json.Json)) {
  case value {
    option.Some(value) -> [#(key, json.bool(value))]
    option.None -> []
  }
}

fn append_optional_bool_field(
  fields: List(#(String, json.Json)),
  key: String,
  value: option.Option(Bool),
) -> List(#(String, json.Json)) {
  list.append(fields, optional_bool_field(key, value))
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
