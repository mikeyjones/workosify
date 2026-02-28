import gleam/option
import gleam/result
import gleam/string
import workos/api_key
import workos/authentication
import workos/config
import workos/feature_flag
import workos/invitation
import workos/jwt
import workos/organization
import workos/session
import workos/user
import workos/types.{
  ConfigError,
  type AuthenticateWithCode,
  type AuthenticateWithEmailVerification,
  type AuthenticateWithMagicAuth,
  type AuthenticateWithOrganizationSelection,
  type AuthenticateWithPassword,
  type AuthenticateWithRefreshToken,
  type AuthenticateWithTotp,
  type AuthenticationResponse,
  type AuthenticateRequestInput,
  type ApiKey,
  type ApiKeyList,
  type AuthorizationUrlInput,
  type CreateApiKeyForOrganization,
  type CreateOrganization,
  type FeatureFlag,
  type FeatureFlagList,
  type ExchangeCodeForSession,
  type ExchangeRefreshTokenForSession,
  type GetLogoutUrlFromSealedSession,
  type GetLogoutUrl,
  type GetLogoutUrlFromSessionCookie,
  type LoadSealedSession,
  type ManagedOrganization,
  type ManagedOrganizationList,
  type VerifyAccessTokenInput,
  type SealedSessionRefreshResult,
  type RefreshSealedSession,
  type CreateUser,
  type JwtClaims,
  type ListUsers,
  type ListInvitations,
  type ManagedUser,
  type ManagedUserList,
  type Invitation,
  type InvitationList,
  type ResendInvitation,
  type SendInvitation,
  type SessionData,
  type UpdateOrganization,
  type UpdateUser,
  type WorkosError,
}

pub type UserManagement {
  UserManagement(
    authenticate_with_code: fn(AuthenticateWithCode) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    authenticate_with_email_verification: fn(AuthenticateWithEmailVerification) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    authenticate_with_magic_auth: fn(AuthenticateWithMagicAuth) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    authenticate_with_organization_selection: fn(
      AuthenticateWithOrganizationSelection,
    ) -> Result(AuthenticationResponse, WorkosError),
    authenticate_with_password: fn(AuthenticateWithPassword) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    authenticate_with_refresh_token: fn(AuthenticateWithRefreshToken) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    authenticate_with_totp: fn(AuthenticateWithTotp) -> Result(
      AuthenticationResponse,
      WorkosError,
    ),
    send_invitation: fn(SendInvitation) -> Result(Invitation, WorkosError),
    get_invitation: fn(String) -> Result(Invitation, WorkosError),
    find_invitation_by_token: fn(String) -> Result(Invitation, WorkosError),
    list_invitations: fn(ListInvitations) -> Result(InvitationList, WorkosError),
    accept_invitation: fn(String) -> Result(Invitation, WorkosError),
    resend_invitation: fn(ResendInvitation) -> Result(Invitation, WorkosError),
    revoke_invitation: fn(String) -> Result(Invitation, WorkosError),
    authorization_url: fn(AuthorizationUrlInput) -> String,
    exchange_code_for_session: fn(ExchangeCodeForSession) -> Result(
      SessionData,
      WorkosError,
    ),
    exchange_refresh_token_for_session: fn(ExchangeRefreshTokenForSession) -> Result(
      SessionData,
      WorkosError,
    ),
    verify_access_token: fn(VerifyAccessTokenInput) -> Result(JwtClaims, WorkosError),
    authenticate_request: fn(AuthenticateRequestInput) -> Result(
      JwtClaims,
      WorkosError,
    ),
    require_permission: fn(JwtClaims, String) -> Result(Nil, WorkosError),
    require_organization: fn(JwtClaims, String) -> Result(Nil, WorkosError),
    now_unix_seconds: fn() -> Int,
    get_logout_url: fn(GetLogoutUrl) -> String,
    get_logout_url_from_session_cookie: fn(GetLogoutUrlFromSessionCookie) -> Result(
      String,
      WorkosError,
    ),
    load_sealed_session: fn(LoadSealedSession) -> Result(SessionData, WorkosError),
    authenticate_sealed_session: fn(LoadSealedSession) -> Result(
      JwtClaims,
      WorkosError,
    ),
    refresh_sealed_session: fn(RefreshSealedSession) -> Result(
      SealedSessionRefreshResult,
      WorkosError,
    ),
    get_logout_url_from_sealed_session: fn(GetLogoutUrlFromSealedSession) -> Result(
      String,
      WorkosError,
    ),
    create_user: fn(CreateUser) -> Result(ManagedUser, WorkosError),
    delete_user: fn(String) -> Result(Nil, WorkosError),
    get_user_by_external_id: fn(String) -> Result(ManagedUser, WorkosError),
    get_user: fn(String) -> Result(ManagedUser, WorkosError),
    list_users: fn(ListUsers) -> Result(ManagedUserList, WorkosError),
    update_user: fn(UpdateUser) -> Result(ManagedUser, WorkosError),
  )
}

pub type OrgManagement {
  OrgManagement(
    create_organization: fn(CreateOrganization) -> Result(
      ManagedOrganization,
      WorkosError,
    ),
    delete_organization: fn(String) -> Result(Nil, WorkosError),
    get_organization_by_external_id: fn(String) -> Result(
      ManagedOrganization,
      WorkosError,
    ),
    get_organization: fn(String) -> Result(ManagedOrganization, WorkosError),
    list_organizations: fn(option.Option(List(String))) -> Result(
      ManagedOrganizationList,
      WorkosError,
    ),
    update_organization: fn(UpdateOrganization) -> Result(
      ManagedOrganization,
      WorkosError,
    ),
  )
}

pub type ApiManagement {
  ApiManagement(
    create_api_key_for_organization: fn(CreateApiKeyForOrganization) -> Result(
      ApiKey,
      WorkosError,
    ),
    list_api_keys_for_organization: fn(String) -> Result(ApiKeyList, WorkosError),
    delete_api_key: fn(String) -> Result(Nil, WorkosError),
    validate_api_key: fn(String) -> Result(option.Option(ApiKey), WorkosError),
  )
}

pub type FeatureManagement {
  FeatureManagement(
    list_feature_flags: fn() -> Result(FeatureFlagList, WorkosError),
    get_feature_flag: fn(String) -> Result(FeatureFlag, WorkosError),
    enable_feature_flag: fn(String) -> Result(FeatureFlag, WorkosError),
    disable_feature_flag: fn(String) -> Result(FeatureFlag, WorkosError),
  )
}

pub type Client {
  Client(
    user_management: UserManagement,
    org_management: OrgManagement,
    api_management: ApiManagement,
    feature_management: FeatureManagement,
  )
}

const placeholder_client_id = "client_required_per_call"
const placeholder_redirect_uri = "http://localhost"
const placeholder_cookie_secret = "wisp_workos_placeholder_cookie_secret"

/// Creates a WorkOS client from an API key.
///
/// This initializer does not read environment variables.
///
/// ## Example
///
/// ```gleam
/// pub fn list_users_example() {
///   let assert Ok(client) = workos.new("sk_test_123")
///
///   let filters = types.ListUsers(email: option.None, organization_id: option.None)
///
///   case client.user_management.list_users(filters) {
///     Ok(users) -> users.data
///     Error(_) -> []
///   }
/// }
/// ```
pub fn new(api_key: String) -> Result(Client, WorkosError) {
  use cfg <- result.try(build_config(api_key, placeholder_client_id))
  Ok(
    Client(
      user_management: user_management(cfg),
      org_management: org_management(cfg),
      api_management: api_management(cfg),
      feature_management: feature_management(cfg),
    ),
  )
}

fn user_management(cfg: config.Config) -> UserManagement {
  UserManagement(
    authenticate_with_code: fn(input: AuthenticateWithCode) {
      authentication.authenticate_with_code(with_client_id(cfg, input.client_id), input)
    },
    authenticate_with_email_verification: fn(input: AuthenticateWithEmailVerification) {
      authentication.authenticate_with_email_verification(
        with_client_id(cfg, input.client_id),
        input,
      )
    },
    authenticate_with_magic_auth: fn(input: AuthenticateWithMagicAuth) {
      authentication.authenticate_with_magic_auth(with_client_id(cfg, input.client_id), input)
    },
    authenticate_with_organization_selection: fn(
      input: AuthenticateWithOrganizationSelection,
    ) {
      authentication.authenticate_with_organization_selection(
        with_client_id(cfg, input.client_id),
        input,
      )
    },
    authenticate_with_password: fn(input: AuthenticateWithPassword) {
      authentication.authenticate_with_password(with_client_id(cfg, input.client_id), input)
    },
    authenticate_with_refresh_token: fn(input: AuthenticateWithRefreshToken) {
      authentication.authenticate_with_refresh_token(
        with_client_id(cfg, input.client_id),
        input,
      )
    },
    authenticate_with_totp: fn(input: AuthenticateWithTotp) {
      authentication.authenticate_with_totp(with_client_id(cfg, input.client_id), input)
    },
    send_invitation: fn(input: SendInvitation) {
      invitation.send(
        cfg,
        input.email,
        input.organization_id,
        input.expires_in_days,
        input.inviter_user_id,
        input.role_slug,
        input.locale,
      )
    },
    get_invitation: fn(invitation_id: String) {
      invitation.get_by_id(cfg, invitation_id)
    },
    find_invitation_by_token: fn(invitation_token: String) {
      invitation.find_by_token(cfg, invitation_token)
    },
    list_invitations: fn(input: ListInvitations) {
      invitation.list(cfg, input.email, input.organization_id)
    },
    accept_invitation: fn(invitation_id: String) {
      invitation.accept(cfg, invitation_id)
    },
    resend_invitation: fn(input: ResendInvitation) {
      invitation.resend(cfg, input.invitation_id, input.locale)
    },
    revoke_invitation: fn(invitation_id: String) {
      invitation.revoke(cfg, invitation_id)
    },
    authorization_url: fn(input: AuthorizationUrlInput) {
      session.authorization_url(with_client_id(cfg, input.client_id), input.state)
    },
    exchange_code_for_session: fn(input: ExchangeCodeForSession) {
      session.exchange_code_for_session(
        with_client_id(cfg, input.client_id),
        input.code,
        input.code_verifier,
        input.now_unix_seconds,
      )
    },
    exchange_refresh_token_for_session: fn(input: ExchangeRefreshTokenForSession) {
      session.exchange_refresh_token_for_session(
        with_client_id(cfg, input.client_id),
        input.refresh_token,
        input.now_unix_seconds,
      )
    },
    verify_access_token: fn(input: VerifyAccessTokenInput) {
      jwt.verify_access_token(
        with_client_id(cfg, input.client_id),
        input.token,
        input.now_unix_seconds,
      )
    },
    authenticate_request: fn(input: AuthenticateRequestInput) {
      session.authenticate_request(
        with_client_id(cfg, input.client_id),
        input.headers,
        input.now_unix_seconds,
      )
    },
    require_permission: session.require_permission,
    require_organization: session.require_organization,
    now_unix_seconds: session.now_unix_seconds,
    get_logout_url: fn(input: GetLogoutUrl) {
      session.get_logout_url(cfg, input)
    },
    get_logout_url_from_session_cookie: fn(input: GetLogoutUrlFromSessionCookie) {
      session.get_logout_url_from_session_cookie(
        with_client_id(cfg, input.client_id),
        input,
      )
    },
    load_sealed_session: fn(input: LoadSealedSession) {
      session.load_sealed_session(with_client_id(cfg, input.client_id), input)
    },
    authenticate_sealed_session: fn(input: LoadSealedSession) {
      session.authenticate_sealed_session(with_client_id(cfg, input.client_id), input)
    },
    refresh_sealed_session: fn(input: RefreshSealedSession) {
      session.refresh_sealed_session(with_client_id(cfg, input.client_id), input)
    },
    get_logout_url_from_sealed_session: fn(input: GetLogoutUrlFromSealedSession) {
      session.get_logout_url_from_sealed_session(
        with_client_id(cfg, input.client_id),
        input,
      )
    },
    create_user: fn(input: CreateUser) {
      user.create(cfg, input)
    },
    delete_user: fn(user_id: String) { user.delete_by_id(cfg, user_id) },
    get_user_by_external_id: fn(external_id: String) {
      user.get_by_external_id(cfg, external_id)
    },
    get_user: fn(user_id: String) { user.get_by_id(cfg, user_id) },
    list_users: fn(input: ListUsers) {
      user.list(cfg, input)
    },
    update_user: fn(input: UpdateUser) {
      user.update(cfg, input)
    },
  )
}

fn org_management(cfg: config.Config) -> OrgManagement {
  OrgManagement(
    create_organization: fn(input: CreateOrganization) {
      organization.create(cfg, input)
    },
    delete_organization: fn(organization_id: String) {
      organization.delete_by_id(cfg, organization_id)
    },
    get_organization_by_external_id: fn(external_id: String) {
      organization.get_by_external_id(cfg, external_id)
    },
    get_organization: fn(organization_id: String) {
      organization.get_by_id(cfg, organization_id)
    },
    list_organizations: fn(domains: option.Option(List(String))) {
      organization.list(cfg, domains)
    },
    update_organization: fn(input: UpdateOrganization) {
      organization.update(cfg, input)
    },
  )
}

fn api_management(cfg: config.Config) -> ApiManagement {
  ApiManagement(
    create_api_key_for_organization: fn(input: CreateApiKeyForOrganization) {
      api_key.create_for_organization(cfg, input)
    },
    list_api_keys_for_organization: fn(organization_id: String) {
      api_key.list_for_organization(cfg, organization_id)
    },
    delete_api_key: fn(api_key_id: String) { api_key.delete_by_id(cfg, api_key_id) },
    validate_api_key: fn(value: String) { api_key.validate(cfg, value) },
  )
}

fn feature_management(cfg: config.Config) -> FeatureManagement {
  FeatureManagement(
    list_feature_flags: fn() { feature_flag.list(cfg) },
    get_feature_flag: fn(slug: String) { feature_flag.get_by_slug(cfg, slug) },
    enable_feature_flag: fn(slug: String) { feature_flag.enable(cfg, slug) },
    disable_feature_flag: fn(slug: String) { feature_flag.disable(cfg, slug) },
  )
}

fn build_config(api_key: String, client_id: String) -> Result(config.Config, WorkosError) {
  config.new(
    client_id: client_id,
    api_key: api_key,
    redirect_uri: placeholder_redirect_uri,
    cookie_secret: placeholder_cookie_secret,
  )
  |> result.map(config.with_cookie_secure(_, False))
  |> result.map_error(fn(err) { ConfigError(string.inspect(err)) })
}

fn with_client_id(cfg: config.Config, client_id: String) -> config.Config {
  config.Config(..cfg, client_id: client_id, jwt_audience: client_id)
}
