import gleam/json
import gleam/option
import workosify/organization
import workosify/types

pub fn parse_organization_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"id\": \"org_123\",
    \"name\": \"Foo Corp\",
    \"allow_profiles_outside_organization\": false,
    \"created_at\": \"2021-06-25T19:07:33.155Z\",
    \"updated_at\": \"2021-06-25T19:07:33.155Z\",
    \"domains\": [
      {
        \"id\": \"org_domain_123\",
        \"domain\": \"foo-corp.com\",
        \"organization_id\": \"org_123\",
        \"state\": \"verified\",
        \"verification_strategy\": \"dns\",
        \"verification_token\": \"token_123\"
      }
    ],
    \"stripe_customer_id\": \"cus_123\",
    \"external_id\": \"external_123\",
    \"metadata\": {
      \"tier\": \"diamond\"
    }
  }
  "

  let assert Ok(decoded) = organization.parse_organization_json(body)

  assert decoded.id == "org_123"
  assert decoded.name == "Foo Corp"
  assert decoded.allow_profiles_outside_organization == option.Some(False)
  assert decoded.stripe_customer_id == option.Some("cus_123")
  assert decoded.external_id == option.Some("external_123")
  assert decoded.domains != []
}

pub fn parse_organization_list_json_decodes_metadata_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"id\": \"org_123\",
        \"name\": \"Foo Corp\",
        \"created_at\": \"2021-06-25T19:07:33.155Z\",
        \"updated_at\": \"2021-06-25T19:07:33.155Z\",
        \"domains\": []
      }
    ],
    \"list_metadata\": {
      \"before\": \"org_122\",
      \"after\": \"org_124\"
    }
  }
  "

  let assert Ok(decoded) = organization.parse_organization_list_json(body)

  assert decoded.before == option.Some("org_122")
  assert decoded.after == option.Some("org_124")
  assert decoded.data != []
}

pub fn parse_organization_json_rejects_unexpected_payload_test() {
  let body =
    "
  {
    \"name\": \"missing-id\"
  }
  "

  let result = organization.parse_organization_json(body)

  case result {
    Error(types.DecodeError(_)) -> Nil
    _ -> panic as "Expected organization decode error"
  }
}

pub fn organization_domain_input_json_shape_test() {
  let input =
    types.OrganizationDomainInput(domain: "foo-corp.com", state: "pending")
  let data =
    json.array([input], fn(value) {
      json.object([
        #("domain", json.string(value.domain)),
        #("state", json.string(value.state)),
      ])
    })

  assert json.to_string(data)
    == "[{\"domain\":\"foo-corp.com\",\"state\":\"pending\"}]"
}
