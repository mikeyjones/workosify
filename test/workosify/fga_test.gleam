import gleam/json
import gleam/option
import workosify/fga
import workosify/types

pub fn parse_fga_resource_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"resource_type\": \"workspace\",
    \"resource_id\": \"ws_123\",
    \"meta\": {
      \"name\": \"Acme Workspace\"
    }
  }
  "

  let assert Ok(decoded) = fga.parse_fga_resource_json(body)
  assert decoded.resource_type == "workspace"
  assert decoded.resource_id == "ws_123"
  assert decoded.meta != option.None
}

pub fn parse_fga_check_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"result\": \"authorized\",
    \"is_implicit\": false,
    \"warrant_token\": \"wrt_123\"
  }
  "

  let assert Ok(decoded) = fga.parse_fga_check_json(body)
  assert decoded.result == "authorized"
  assert !decoded.is_implicit
  assert decoded.warrant_token == "wrt_123"
}

pub fn parse_fga_query_result_list_json_decodes_core_fields_test() {
  let body =
    "
  {
    \"data\": [
      {
        \"resource_type\": \"workspace\",
        \"resource_id\": \"ws_123\",
        \"relation\": \"editor\",
        \"warrant\": {
          \"resource_type\": \"workspace\",
          \"resource_id\": \"ws_123\",
          \"relation\": \"editor\",
          \"subject\": {
            \"resource_type\": \"user\",
            \"resource_id\": \"user_123\"
          }
        },
        \"is_implicit\": false,
        \"meta\": {\"name\": \"Acme Workspace\"}
      }
    ],
    \"list_metadata\": {
      \"before\": null,
      \"after\": \"cursor_1\"
    }
  }
  "

  let assert Ok(decoded) = fga.parse_fga_query_result_list_json(body)
  assert decoded.after == option.Some("cursor_1")
  assert decoded.data != []
}

pub fn fga_input_helpers_build_expected_shapes_test() {
  let resource =
    types.FgaResource(
      resource_type: "workspace",
      resource_id: "ws_123",
      meta: option.Some(json.object([#("name", json.string("Acme"))])),
    )

  let subject =
    types.FgaSubject(
      resource_type: "user",
      resource_id: "user_123",
      relation: option.None,
    )

  let warrant =
    types.WriteFgaWarrant(
      op: option.None,
      resource: resource,
      relation: "editor",
      subject: subject,
      policy: option.None,
    )

  assert warrant.relation == "editor"
}
