import gleam/option
import workosify/invitation
import workosify/types

pub fn parse_invitation_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"id\": \"invitation_123\",
    \"email\": \"marcelina@example.com\",
    \"state\": \"pending\",
    \"accepted_at\": null,
    \"revoked_at\": null,
    \"expires_at\": \"2021-07-01T19:07:33.155Z\",
    \"token\": \"token_123\",
    \"accept_invitation_url\": \"https://example.com/invite?invitation_token=token_123\",
    \"organization_id\": \"org_123\",
    \"inviter_user_id\": \"user_456\",
    \"accepted_user_id\": null,
    \"created_at\": \"2021-06-25T19:07:33.155Z\",
    \"updated_at\": \"2021-06-25T19:07:33.155Z\"
  }
  "

  let assert Ok(decoded) = invitation.parse_invitation_json(body)

  assert decoded.id == "invitation_123"
  assert decoded.email == "marcelina@example.com"
  assert decoded.state == "pending"
  assert decoded.organization_id == option.Some("org_123")
  assert decoded.inviter_user_id == option.Some("user_456")
  assert decoded.accepted_user_id == option.None
}

pub fn parse_invitation_list_json_decodes_data_and_metadata_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"id\": \"invitation_123\",
        \"email\": \"marcelina@example.com\",
        \"state\": \"pending\",
        \"accepted_at\": null,
        \"revoked_at\": null,
        \"expires_at\": \"2021-07-01T19:07:33.155Z\",
        \"token\": \"token_123\",
        \"accept_invitation_url\": \"https://example.com/invite?invitation_token=token_123\",
        \"organization_id\": \"org_123\",
        \"inviter_user_id\": \"user_456\",
        \"accepted_user_id\": null,
        \"created_at\": \"2021-06-25T19:07:33.155Z\",
        \"updated_at\": \"2021-06-25T19:07:33.155Z\"
      }
    ],
    \"list_metadata\": {
      \"before\": \"invitation_before\",
      \"after\": \"invitation_after\"
    }
  }
  "

  let assert Ok(decoded) = invitation.parse_invitation_list_json(body)

  assert decoded.before == option.Some("invitation_before")
  assert decoded.after == option.Some("invitation_after")
  assert decoded.data != []
}

pub fn parse_invitation_list_json_defaults_empty_metadata_test() {
  let body =
    "
  {
    \"data\": []
  }
  "

  let assert Ok(decoded) = invitation.parse_invitation_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.None
  assert decoded.data == []
}

pub fn parse_invitation_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"email\": \"missing-id@example.com\"
  }
  "

  let result = invitation.parse_invitation_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected invitation decode error"
  }
}
