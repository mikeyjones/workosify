import gleam/option
import workosify/role
import workosify/types

pub fn parse_role_json_decodes_environment_role_test() {
  let body =
    "
  {
    \"id\": \"role_123\",
    \"slug\": \"admin\",
    \"name\": \"Administrator\",
    \"description\": \"Full access\",
    \"type\": \"EnvironmentRole\",
    \"permissions\": [\"users:read\", \"users:write\"],
    \"created_at\": \"2025-08-04T19:07:33.155Z\",
    \"updated_at\": \"2025-08-04T19:07:33.155Z\"
  }
  "

  let assert Ok(decoded) = role.parse_role_json(body)

  assert decoded.slug == "admin"
  assert decoded.role_type == "EnvironmentRole"
  assert decoded.description == option.Some("Full access")
  assert decoded.permissions == ["users:read", "users:write"]
}

pub fn parse_role_list_json_decodes_list_without_metadata_test() {
  let body =
    "
  {
    \"object\": \"list\",
    \"data\": [
      {
        \"id\": \"role_123\",
        \"slug\": \"admin\",
        \"name\": \"Administrator\",
        \"description\": null,
        \"type\": \"EnvironmentRole\",
        \"permissions\": [\"users:read\"],
        \"created_at\": \"2025-08-04T19:07:33.155Z\",
        \"updated_at\": \"2025-08-04T19:07:33.155Z\"
      },
      {
        \"id\": \"role_456\",
        \"slug\": \"org-billing-admin\",
        \"name\": \"Billing Admin\",
        \"description\": \"Can manage billing\",
        \"type\": \"OrganizationRole\",
        \"permissions\": [\"billing:read\", \"billing:write\"],
        \"created_at\": \"2025-08-04T19:07:33.155Z\",
        \"updated_at\": \"2025-08-04T19:07:33.155Z\"
      }
    ]
  }
  "

  let assert Ok(decoded) = role.parse_role_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.None
  assert decoded.data != []
}

pub fn parse_role_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"slug\": \"missing-most-fields\"
  }
  "

  let result = role.parse_role_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected role decode error"
  }
}
