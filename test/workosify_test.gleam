import gleam/json
import gleam/option
import gleeunit
import workosify
import workosify/types

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn new_client_creates_manager_groups_test() {
  let assert Ok(client) = workosify.new("sk_test_123")
  let _ = client.user_management
  let _ = client.org_management
  let _ = client.api_management
  let _ = client.feature_management
  let _ = client.role_management
  let _ = client.permission_management
  let _ = client.fga_management
}

pub fn update_user_accepts_typed_payload_test() {
  let assert Ok(client) = workosify.new("sk_test_123")
  let input =
    types.UpdateUser(
      user_id: "user_123",
      email: option.None,
      first_name: option.Some("Marcelina"),
      last_name: option.Some("Davis"),
      email_verified: option.None,
      password: option.None,
      password_hash: option.None,
      password_hash_type: option.None,
      external_id: option.None,
      locale: option.Some("en-US"),
    )

  let _ = client.user_management.update_user(input)
}

pub fn list_users_accepts_typed_payload_test() {
  let assert Ok(client) = workosify.new("sk_test_123")
  let filters =
    types.ListUsers(
      email: option.Some("marcelina@example.com"),
      organization_id: option.None,
    )

  let _ = client.user_management.list_users(filters)
}

pub fn user_management_exposes_authentication_helpers_test() {
  let assert Ok(client) = workosify.new("sk_test_123")

  let code_input =
    types.AuthenticateWithCode(
      client_id: "client_123",
      code: "code_123",
      code_verifier: option.Some("verifier_123"),
      invitation_token: option.None,
      ip_address: option.Some("192.0.2.1"),
      user_agent: option.Some("Mozilla/5.0"),
    )
  let _ = client.user_management.authenticate_with_code(code_input)

  let refresh_input =
    types.AuthenticateWithRefreshToken(
      client_id: "client_123",
      refresh_token: "refresh_123",
      organization_id: option.None,
      ip_address: option.None,
      user_agent: option.None,
    )
  let _ = client.user_management.authenticate_with_refresh_token(refresh_input)
}

pub fn user_management_exposes_invitation_helpers_test() {
  let assert Ok(client) = workosify.new("sk_test_123")

  let send_input =
    types.SendInvitation(
      email: "marcelina@example.com",
      organization_id: option.Some("org_123"),
      expires_in_days: option.Some(7),
      inviter_user_id: option.Some("user_admin_123"),
      role_slug: option.Some("member"),
      locale: option.Some("en"),
    )
  let _ = client.user_management.send_invitation(send_input)
  let _ = client.user_management.get_invitation("inv_123")
  let _ = client.user_management.find_invitation_by_token("inv_token_123")

  let list_input =
    types.ListInvitations(
      email: option.Some("marcelina@example.com"),
      organization_id: option.Some("org_123"),
    )
  let _ = client.user_management.list_invitations(list_input)
  let _ = client.user_management.accept_invitation("inv_123")

  let resend_input =
    types.ResendInvitation(invitation_id: "inv_123", locale: option.Some("en"))
  let _ = client.user_management.resend_invitation(resend_input)
  let _ = client.user_management.revoke_invitation("inv_123")
}

pub fn create_and_update_organization_accept_typed_payloads_test() {
  let assert Ok(client) = workosify.new("sk_test_123")

  let create_input =
    types.CreateOrganization(
      name: "Foo Corp",
      domain_data: option.Some([
        types.OrganizationDomainInput(domain: "foo-corp.com", state: "pending"),
      ]),
      external_id: option.Some("external_123"),
      metadata: option.Some(json.object([#("tier", json.string("diamond"))])),
    )
  let _ = client.org_management.create_organization(create_input)

  let update_input =
    types.UpdateOrganization(
      organization_id: "org_123",
      name: option.Some("Foo Corp Updated"),
      domain_data: option.None,
      stripe_customer_id: option.Some("cus_123"),
      external_id: option.None,
      metadata: option.Some(json.object([#("tier", json.string("platinum"))])),
    )
  let _ = client.org_management.update_organization(update_input)
}

pub fn create_api_key_for_organization_accepts_typed_payload_test() {
  let assert Ok(client) = workosify.new("sk_test_123")
  let input =
    types.CreateApiKeyForOrganization(
      organization_id: "org_123",
      name: "Production API Key",
      permissions: option.Some(["posts:read", "posts:write"]),
    )

  let _ = client.api_management.create_api_key_for_organization(input)
}

pub fn user_management_exposes_session_helpers_test() {
  let assert Ok(client) = workosify.new("sk_test_123")
  let _ = client.user_management.now_unix_seconds()
  let _ =
    client.user_management.authorization_url(types.AuthorizationUrlInput(
      client_id: "client_123",
      redirect_url: "http://localhost:8000/callback",
      state: "state_abc",
    ))

  let exchange_code =
    types.ExchangeCodeForSession(
      client_id: "client_123",
      code: "code_123",
      code_verifier: option.None,
      now_unix_seconds: 1_800_000_000,
    )
  let _ = client.user_management.exchange_code_for_session(exchange_code)

  let exchange_refresh =
    types.ExchangeRefreshTokenForSession(
      client_id: "client_123",
      refresh_token: "refresh_123",
      now_unix_seconds: 1_800_000_000,
    )
  let _ =
    client.user_management.exchange_refresh_token_for_session(exchange_refresh)

  let logout_input =
    types.GetLogoutUrl(
      session_id: "session_123",
      return_to: option.Some("https://example.com/signed-out"),
    )
  let _ = client.user_management.get_logout_url(logout_input)

  let logout_from_cookie_input =
    types.GetLogoutUrlFromSessionCookie(
      client_id: "client_123",
      session_cookie: "signed_cookie_123",
      now_unix_seconds: 1_800_000_000,
      return_to: option.None,
    )
  let _ =
    client.user_management.get_logout_url_from_session_cookie(
      logout_from_cookie_input,
    )

  let sealed_session_input =
    types.LoadSealedSession(
      client_id: "client_123",
      session_data: "sealed_session_data",
      cookie_password: "super-secret",
      now_unix_seconds: 1_800_000_000,
    )
  let _ = client.user_management.load_sealed_session(sealed_session_input)
  let _ =
    client.user_management.authenticate_sealed_session(sealed_session_input)

  let refresh_sealed_session_input =
    types.RefreshSealedSession(
      client_id: "client_123",
      session_data: "sealed_session_data",
      cookie_password: "super-secret",
      now_unix_seconds: 1_800_000_000,
    )
  let _ =
    client.user_management.refresh_sealed_session(refresh_sealed_session_input)

  let logout_from_sealed_input =
    types.GetLogoutUrlFromSealedSession(
      client_id: "client_123",
      session_data: "sealed_session_data",
      cookie_password: "super-secret",
      now_unix_seconds: 1_800_000_000,
      return_to: option.Some("https://example.com/signed-out"),
    )
  let _ =
    client.user_management.get_logout_url_from_sealed_session(
      logout_from_sealed_input,
    )
}
