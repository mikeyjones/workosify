import gleam/option
import workosify/feature_flag
import workosify/types

pub fn parse_feature_flag_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"id\": \"flag_123\",
    \"name\": \"Advanced Analytics\",
    \"slug\": \"advanced-analytics\",
    \"description\": \"Enable advanced analytics dashboard feature\",
    \"tags\": [\"reports\"],
    \"enabled\": true,
    \"default_value\": false,
    \"created_at\": \"2025-08-04T19:07:33.155Z\",
    \"updated_at\": \"2025-08-04T19:07:33.155Z\"
  }
  "

  let assert Ok(decoded) = feature_flag.parse_feature_flag_json(body)

  assert decoded.id == "flag_123"
  assert decoded.slug == "advanced-analytics"
  assert decoded.description
    == option.Some("Enable advanced analytics dashboard feature")
  assert decoded.enabled
  assert !decoded.default_value
}

pub fn parse_feature_flag_list_json_decodes_metadata_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"id\": \"flag_123\",
        \"name\": \"Advanced Analytics\",
        \"slug\": \"advanced-analytics\",
        \"description\": null,
        \"tags\": [\"reports\"],
        \"enabled\": true,
        \"default_value\": true,
        \"created_at\": \"2025-08-04T19:07:33.155Z\",
        \"updated_at\": \"2025-08-04T19:07:33.155Z\"
      }
    ],
    \"list_metadata\": {
      \"before\": null,
      \"after\": \"flag_124\"
    }
  }
  "

  let assert Ok(decoded) = feature_flag.parse_feature_flag_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.Some("flag_124")
  assert decoded.data != []
}

pub fn parse_feature_flag_list_json_defaults_empty_metadata_test() {
  let body =
    "
  {
    \"data\": []
  }
  "

  let assert Ok(decoded) = feature_flag.parse_feature_flag_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.None
  assert decoded.data == []
}

pub fn parse_feature_flag_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"slug\": \"missing-most-fields\"
  }
  "

  let result = feature_flag.parse_feature_flag_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected feature flag decode error"
  }
}
