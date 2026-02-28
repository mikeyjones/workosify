import gleam/option
import workosify/types
import workosify/user

pub fn parse_user_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"id\": \"user_123\",
    \"email\": \"marcelina@example.com\",
    \"first_name\": \"Marcelina\",
    \"last_name\": \"Davis\",
    \"email_verified\": true,
    \"profile_picture_url\": \"https://workoscdn.com/images/v1/123abc\",
    \"last_sign_in_at\": \"2021-06-25T19:07:33.155Z\",
    \"external_id\": \"external_123\",
    \"metadata\": {\"timezone\": \"America/New_York\"},
    \"locale\": \"en-US\",
    \"created_at\": \"2021-06-25T19:07:33.155Z\",
    \"updated_at\": \"2021-06-25T19:07:33.155Z\"
  }
  "

  let assert Ok(decoded) = user.parse_user_json(body)

  assert decoded.id == "user_123"
  assert decoded.email == "marcelina@example.com"
  assert decoded.first_name == option.Some("Marcelina")
  assert decoded.email_verified
  assert decoded.locale == option.Some("en-US")
}

pub fn parse_user_list_json_decodes_data_and_metadata_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"id\": \"user_123\",
        \"email\": \"marcelina@example.com\",
        \"first_name\": \"Marcelina\",
        \"last_name\": \"Davis\",
        \"email_verified\": true,
        \"profile_picture_url\": null,
        \"last_sign_in_at\": null,
        \"external_id\": null,
        \"metadata\": {},
        \"locale\": null,
        \"created_at\": \"2021-06-25T19:07:33.155Z\",
        \"updated_at\": \"2021-06-25T19:07:33.155Z\"
      }
    ],
    \"list_metadata\": {
      \"before\": \"user_122\",
      \"after\": \"user_124\"
    }
  }
  "

  let assert Ok(decoded) = user.parse_user_list_json(body)

  assert decoded.before == option.Some("user_122")
  assert decoded.after == option.Some("user_124")
  assert decoded.data != []
}

pub fn parse_user_list_json_defaults_empty_metadata_test() {
  let body =
    "
  {
    \"data\": []
  }
  "

  let assert Ok(decoded) = user.parse_user_list_json(body)

  assert decoded.before == option.None
  assert decoded.after == option.None
  assert decoded.data == []
}

pub fn parse_user_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"email\": \"missing-id@example.com\"
  }
  "

  let result = user.parse_user_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected user decode error"
  }
}
