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
  type FeatureFlag, type FeatureFlagList, type ManagedUser, type WorkosError,
  DecodeError, FeatureFlag, FeatureFlagList, HttpError,
}

const feature_flags_path = "/feature-flags"

pub fn run_if_enabled(
  feature_flag: FeatureFlag,
  callback: fn() -> return_type,
) -> option.Option(return_type) {
  case feature_flag.enabled {
    True -> option.Some(callback())
    False -> option.None
  }
}

pub fn run_if_enabled_or_default(
  feature_flag: FeatureFlag,
  callback: fn() -> return_type,
  default_callback: fn() -> return_type,
) -> return_type {
  case feature_flag.enabled {
    True -> callback()
    False -> default_callback()
  }
}

pub fn list(config: Config) -> Result(FeatureFlagList, WorkosError) {
  use req <- result.try(
    request.to(config.api_base_url <> feature_flags_path)
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS feature flags endpoint URL")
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
    operation: "list feature flags",
    status: response.status,
    body: response.body,
  ))

  parse_feature_flag_list_json(response.body)
}

pub fn get_by_slug(
  config: Config,
  slug: String,
) -> Result(FeatureFlag, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> feature_flags_path
      <> "/"
      <> uri.percent_encode(slug),
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS feature flag endpoint URL")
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
    operation: "get feature flag",
    status: response.status,
    body: response.body,
  ))

  parse_feature_flag_json(response.body)
}

pub fn enable(config: Config, slug: String) -> Result(FeatureFlag, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> feature_flags_path
      <> "/"
      <> uri.percent_encode(slug)
      <> "/enable",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS feature flag enable endpoint URL")
    }),
  )

  let req =
    req
    |> request.set_method(http.Put)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(
    operation: "enable feature flag",
    status: response.status,
    body: response.body,
  ))

  parse_feature_flag_json(response.body)
}

pub fn disable(config: Config, slug: String) -> Result(FeatureFlag, WorkosError) {
  use req <- result.try(
    request.to(
      config.api_base_url
      <> feature_flags_path
      <> "/"
      <> uri.percent_encode(slug)
      <> "/disable",
    )
    |> result.map_error(fn(_) {
      HttpError("Invalid WorkOS feature flag disable endpoint URL")
    }),
  )

  let req =
    req
    |> request.set_method(http.Put)
    |> request.set_header("authorization", "Bearer " <> config.api_key)
    |> request.set_header("accept", "application/json")

  use response <- result.try(
    httpc.send(req)
    |> result.map_error(fn(_) { HttpError("Failed to reach WorkOS API") }),
  )

  use _ <- result.try(ensure_success_response(
    operation: "disable feature flag",
    status: response.status,
    body: response.body,
  ))

  parse_feature_flag_json(response.body)
}

pub fn parse_feature_flag_json(body: String) -> Result(FeatureFlag, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, feature_flag_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS feature flag payload")
  })
}

pub fn parse_feature_flag_list_json(
  body: String,
) -> Result(FeatureFlagList, WorkosError) {
  use dynamic <- result.try(
    json.parse(body, decode.dynamic)
    |> result.map_error(fn(_) {
      DecodeError("WorkOS response was not valid JSON")
    }),
  )

  decode.run(dynamic, feature_flag_list_decoder())
  |> result.map_error(fn(_) {
    DecodeError("Unexpected WorkOS feature flag list payload")
  })
}

fn feature_flag_list_decoder() -> decode.Decoder(FeatureFlagList) {
  use data <- decode.field("data", decode.list(feature_flag_decoder()))
  use list_metadata <- decode.optional_field(
    "list_metadata",
    option.None,
    decode.optional(list_metadata_decoder()),
  )

  let #(before, after) = case list_metadata {
    option.Some(metadata) -> metadata
    option.None -> #(option.None, option.None)
  }

  decode.success(FeatureFlagList(data: data, before: before, after: after))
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

fn feature_flag_decoder() -> decode.Decoder(FeatureFlag) {
  use id <- decode.field("id", decode.string)
  use name <- decode.field("name", decode.string)
  use slug <- decode.field("slug", decode.string)
  use description <- decode.optional_field(
    "description",
    option.None,
    decode.optional(decode.string),
  )
  use tags <- decode.optional_field("tags", [], decode.list(decode.string))
  use enabled <- decode.field("enabled", decode.bool)
  use default_value <- decode.field("default_value", decode.bool)
  use created_at <- decode.field("created_at", decode.string)
  use updated_at <- decode.field("updated_at", decode.string)

  decode.success(FeatureFlag(
    id: id,
    name: name,
    slug: slug,
    description: description,
    tags: tags,
    enabled: enabled,
    default_value: default_value,
    created_at: created_at,
    updated_at: updated_at,
  ))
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
