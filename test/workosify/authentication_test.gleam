import gleam/option
import workosify/authentication
import workosify/types

pub fn parse_authentication_response_json_decodes_session_response_test() {
  let body =
    "
  {
    \"user\": {
      \"id\": \"user_123\",
      \"email\": \"marcelina.davis@example.com\",
      \"first_name\": \"Marcelina\",
      \"last_name\": \"Davis\",
      \"email_verified\": true,
      \"profile_picture_url\": \"https://workoscdn.com/images/v1/123abc\",
      \"created_at\": \"2021-06-25T19:07:33.155Z\",
      \"updated_at\": \"2021-06-25T19:07:33.155Z\"
    },
    \"organization_id\": \"org_123\",
    \"access_token\": \"access_123\",
    \"refresh_token\": \"refresh_123\",
    \"authentication_method\": \"Password\",
    \"impersonator\": {
      \"email\": \"admin@foocorp.com\",
      \"reason\": \"Investigating account issue.\"
    }
  }
  "

  let assert Ok(decoded) =
    authentication.parse_authentication_response_json(body)

  assert decoded.user.id == "user_123"
  assert decoded.organization_id == option.Some("org_123")
  assert decoded.access_token == option.Some("access_123")
  assert decoded.refresh_token == option.Some("refresh_123")
  assert decoded.authentication_method == option.Some("Password")
}

pub fn parse_authentication_response_json_accepts_minimal_payload_test() {
  let body =
    "
  {
    \"user\": {
      \"id\": \"user_123\",
      \"email\": \"marcelina.davis@example.com\",
      \"first_name\": null,
      \"last_name\": null,
      \"email_verified\": true,
      \"profile_picture_url\": null,
      \"created_at\": \"2021-06-25T19:07:33.155Z\",
      \"updated_at\": \"2021-06-25T19:07:33.155Z\"
    }
  }
  "

  let assert Ok(decoded) =
    authentication.parse_authentication_response_json(body)

  assert decoded.organization_id == option.None
  assert decoded.access_token == option.None
  assert decoded.refresh_token == option.None
  assert decoded.authentication_method == option.None
  assert decoded.impersonator == option.None
}

pub fn parse_authentication_response_json_rejects_invalid_payload_test() {
  let body =
    "
  {
    \"organization_id\": \"org_123\"
  }
  "

  case authentication.parse_authentication_response_json(body) {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected decode error for invalid authentication payload"
  }
}
