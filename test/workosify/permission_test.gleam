import gleam/option
import workosify/permission
import workosify/types

pub fn parse_permission_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"id\": \"perm_123\",
    \"slug\": \"documents:read\",
    \"name\": \"Read Documents\",
    \"description\": \"Allows reading documents\",
    \"system\": false,
    \"created_at\": \"2025-08-04T19:07:33.155Z\",
    \"updated_at\": \"2025-08-04T19:07:33.155Z\"
  }
  "

  let assert Ok(decoded) = permission.parse_permission_json(body)

  assert decoded.slug == "documents:read"
  assert decoded.name == "Read Documents"
  assert decoded.description == option.Some("Allows reading documents")
  assert !decoded.system
}

pub fn parse_permission_list_json_decodes_metadata_test() {
  let body =
    "
  {
    \"object\": \"list\",
    \"data\": [
      {
        \"id\": \"perm_123\",
        \"slug\": \"documents:read\",
        \"name\": \"Read Documents\",
        \"description\": null,
        \"system\": false,
        \"created_at\": \"2025-08-04T19:07:33.155Z\",
        \"updated_at\": \"2025-08-04T19:07:33.155Z\"
      }
    ],
    \"list_metadata\": {
      \"before\": null,
      \"after\": \"perm_124\"
    }
  }
  "

  let assert Ok(decoded) = permission.parse_permission_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.Some("perm_124")
  assert decoded.data != []
}

pub fn parse_permission_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"slug\": \"missing-most-fields\"
  }
  "

  let result = permission.parse_permission_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected permission decode error"
  }
}
