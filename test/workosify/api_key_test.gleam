import gleam/option
import workosify/api_key
import workosify/types

pub fn parse_api_key_json_decodes_create_response_test() {
  let body =
    "
  {
    \"id\": \"api_key_123\",
    \"owner\": {
      \"type\": \"organization\",
      \"id\": \"org_123\"
    },
    \"name\": \"Production API Key\",
    \"value\": \"sk_abcdefghijklmnop123456\",
    \"obfuscated_value\": \"sk_...3456\",
    \"permissions\": [\"posts:read\", \"posts:write\"],
    \"created_at\": \"2021-06-25T19:07:33.155Z\",
    \"updated_at\": \"2021-06-25T19:07:33.155Z\",
    \"last_used_at\": null
  }
  "

  let assert Ok(decoded) = api_key.parse_api_key_json(body)

  assert decoded.id == "api_key_123"
  assert decoded.owner.id == "org_123"
  assert decoded.owner.owner_type == "organization"
  assert decoded.value == option.Some("sk_abcdefghijklmnop123456")
  assert decoded.permissions == ["posts:read", "posts:write"]
}

pub fn parse_api_key_list_json_decodes_data_and_metadata_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"id\": \"api_key_123\",
        \"owner\": {
          \"type\": \"organization\",
          \"id\": \"org_123\"
        },
        \"name\": \"Production API Key\",
        \"obfuscated_value\": \"sk_...3456\",
        \"permissions\": [\"posts:read\"],
        \"created_at\": \"2021-06-25T19:07:33.155Z\",
        \"updated_at\": \"2021-06-25T19:07:33.155Z\",
        \"last_used_at\": \"2021-06-25T19:07:33.155Z\"
      }
    ],
    \"list_metadata\": {
      \"before\": null,
      \"after\": \"api_key_456\"
    }
  }
  "

  let assert Ok(decoded) = api_key.parse_api_key_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.Some("api_key_456")
  assert decoded.data != []
}

pub fn parse_api_key_validation_json_returns_some_when_valid_test() {
  let body =
    "
  {
    \"api_key\": {
      \"id\": \"api_key_123\",
      \"owner\": {
        \"type\": \"organization\",
        \"id\": \"org_123\"
      },
      \"name\": \"Production API Key\",
      \"obfuscated_value\": \"sk_...3456\",
      \"permissions\": [\"posts:read\"],
      \"created_at\": \"2021-06-25T19:07:33.155Z\",
      \"updated_at\": \"2021-06-25T19:07:33.155Z\",
      \"last_used_at\": null
    }
  }
  "

  let assert Ok(decoded) = api_key.parse_api_key_validation_json(body)

  assert decoded != option.None
}

pub fn parse_api_key_validation_json_returns_none_when_invalid_test() {
  let body =
    "
  {
    \"api_key\": null
  }
  "

  let assert Ok(decoded) = api_key.parse_api_key_validation_json(body)

  assert decoded == option.None
}

pub fn parse_api_key_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"name\": \"missing-owner-and-id\"
  }
  "

  let result = api_key.parse_api_key_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected API key decode error"
  }
}
