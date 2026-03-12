import gleam/http/cookie
import gleam/json
import gleam/option
import gleam/result
import gleam/string
import workosify/api_key
import workosify/authentication
import workosify/config
import workosify/feature_flag
import workosify/fga
import workosify/invitation
import workosify/jwt
import workosify/organization
import workosify/permission
import workosify/role
import workosify/session
import workosify/types.{
  type ApiKey, type ApiKeyList, type AuthenticateRequestInput,
  type AuthenticateWithCode, type AuthenticateWithEmailVerification,
  type AuthenticateWithMagicAuth, type AuthenticateWithOrganizationSelection,
  type AuthenticateWithPassword, type AuthenticateWithRefreshToken,
  type AuthenticateWithTotp, type AuthenticationResponse,
  type AuthorizationUrlInput, type BatchWriteFgaResources, type CheckFgaInput,
  type CheckFgaWarrant, type CreateApiKeyForOrganization, type CreateFgaResource,
  type CreateOrganization, type CreatePermission, type CreateRole,
  type CreateUser, type ExchangeCodeForSession,
  type ExchangeRefreshTokenForSession, type FeatureFlag, type FeatureFlagList,
  type FgaCheckResult, type FgaQueryResultList, type FgaResource,
  type FgaResourceList, type FgaSubject, type FgaWarrantList, type GetLogoutUrl,
  type GetLogoutUrlFromSealedSession, type GetLogoutUrlFromSessionCookie,
  type Invitation, type InvitationList, type JwtClaims, type ListInvitations,
  type ListUsers, type LoadSealedSession, type ManagedOrganization,
  type ManagedOrganizationList, type ManagedUser, type ManagedUserList,
  type OrganizationDomainInput, type Permission, type PermissionList,
  type QueryFgaInput, type RefreshSealedSession, type ResendInvitation,
  type Role, type RoleList, type SealedSessionRefreshResult, type SendInvitation,
  type SessionData, type UpdateFgaResource, type UpdateOrganization,
  type UpdatePermission, type UpdateRole, type UpdateUser,
  type VerifyAccessTokenInput, type WorkosError, type WriteFgaWarrant,
  AuthenticateRequestInput, AuthenticateWithCode,
  AuthenticateWithEmailVerification, AuthenticateWithMagicAuth,
  AuthenticateWithOrganizationSelection, AuthenticateWithPassword,
  AuthenticateWithRefreshToken, AuthenticateWithTotp, AuthorizationUrlInput,
  BatchWriteFgaResources, CheckFgaInput, CheckFgaWarrant, ConfigError,
  CreateApiKeyForOrganization, CreateFgaResource, CreateOrganization,
  CreatePermission, CreateRole, CreateUser, ExchangeCodeForSession,
  ExchangeRefreshTokenForSession, FgaResource, FgaSubject, GetLogoutUrl,
  GetLogoutUrlFromSealedSession, GetLogoutUrlFromSessionCookie, ListInvitations,
  ListUsers, LoadSealedSession, OrganizationDomainInput, QueryFgaInput,
  RefreshSealedSession, ResendInvitation, SendInvitation, UpdateFgaResource,
  UpdateOrganization, UpdatePermission, UpdateRole, UpdateUser,
  VerifyAccessTokenInput, WriteFgaWarrant,
}
import workosify/user

pub type UserManagement {
  UserManagement(
    authenticate_with_code: fn(AuthenticateWithCode) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_email_verification: fn(AuthenticateWithEmailVerification) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_magic_auth: fn(AuthenticateWithMagicAuth) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_organization_selection: fn(
      AuthenticateWithOrganizationSelection,
    ) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_password: fn(AuthenticateWithPassword) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_refresh_token: fn(AuthenticateWithRefreshToken) ->
      Result(AuthenticationResponse, WorkosError),
    authenticate_with_totp: fn(AuthenticateWithTotp) ->
      Result(AuthenticationResponse, WorkosError),
    send_invitation: fn(SendInvitation) -> Result(Invitation, WorkosError),
    get_invitation: fn(String) -> Result(Invitation, WorkosError),
    find_invitation_by_token: fn(String) -> Result(Invitation, WorkosError),
    list_invitations: fn(ListInvitations) -> Result(InvitationList, WorkosError),
    accept_invitation: fn(String) -> Result(Invitation, WorkosError),
    resend_invitation: fn(ResendInvitation) -> Result(Invitation, WorkosError),
    revoke_invitation: fn(String) -> Result(Invitation, WorkosError),
    authorization_url: fn(AuthorizationUrlInput) -> String,
    exchange_code_for_session: fn(ExchangeCodeForSession) ->
      Result(SessionData, WorkosError),
    exchange_refresh_token_for_session: fn(ExchangeRefreshTokenForSession) ->
      Result(SessionData, WorkosError),
    verify_access_token: fn(VerifyAccessTokenInput) ->
      Result(JwtClaims, WorkosError),
    authenticate_request: fn(AuthenticateRequestInput) ->
      Result(JwtClaims, WorkosError),
    require_permission: fn(JwtClaims, String) -> Result(Nil, WorkosError),
    require_organization: fn(JwtClaims, String) -> Result(Nil, WorkosError),
    now_unix_seconds: fn() -> Int,
    get_logout_url: fn(GetLogoutUrl) -> String,
    get_logout_url_from_session_cookie: fn(GetLogoutUrlFromSessionCookie) ->
      Result(String, WorkosError),
    load_sealed_session: fn(LoadSealedSession) ->
      Result(SessionData, WorkosError),
    authenticate_sealed_session: fn(LoadSealedSession) ->
      Result(JwtClaims, WorkosError),
    refresh_sealed_session: fn(RefreshSealedSession) ->
      Result(SealedSessionRefreshResult, WorkosError),
    get_logout_url_from_sealed_session: fn(GetLogoutUrlFromSealedSession) ->
      Result(String, WorkosError),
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
    create_organization: fn(CreateOrganization) ->
      Result(ManagedOrganization, WorkosError),
    delete_organization: fn(String) -> Result(Nil, WorkosError),
    get_organization_by_external_id: fn(String) ->
      Result(ManagedOrganization, WorkosError),
    get_organization: fn(String) -> Result(ManagedOrganization, WorkosError),
    list_organizations: fn(option.Option(List(String))) ->
      Result(ManagedOrganizationList, WorkosError),
    update_organization: fn(UpdateOrganization) ->
      Result(ManagedOrganization, WorkosError),
  )
}

pub type ApiManagement {
  ApiManagement(
    create_api_key_for_organization: fn(CreateApiKeyForOrganization) ->
      Result(ApiKey, WorkosError),
    list_api_keys_for_organization: fn(String) ->
      Result(ApiKeyList, WorkosError),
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

pub type RoleManagement {
  RoleManagement(
    list_environment_roles: fn() -> Result(RoleList, WorkosError),
    get_environment_role: fn(String) -> Result(Role, WorkosError),
    create_environment_role: fn(CreateRole) -> Result(Role, WorkosError),
    update_environment_role: fn(String, UpdateRole) -> Result(Role, WorkosError),
    set_environment_role_permissions: fn(String, List(String)) ->
      Result(Role, WorkosError),
    add_environment_role_permission: fn(String, String) ->
      Result(Role, WorkosError),
    list_organization_roles: fn(String) -> Result(RoleList, WorkosError),
    get_organization_role: fn(String, String) -> Result(Role, WorkosError),
    create_organization_role: fn(String, CreateRole) ->
      Result(Role, WorkosError),
    update_organization_role: fn(String, String, UpdateRole) ->
      Result(Role, WorkosError),
    delete_organization_role: fn(String, String) -> Result(Nil, WorkosError),
    set_organization_role_permissions: fn(String, String, List(String)) ->
      Result(Role, WorkosError),
    add_organization_role_permission: fn(String, String, String) ->
      Result(Role, WorkosError),
    remove_organization_role_permission: fn(String, String, String) ->
      Result(Role, WorkosError),
  )
}

pub type PermissionManagement {
  PermissionManagement(
    list_permissions: fn() -> Result(PermissionList, WorkosError),
    get_permission: fn(String) -> Result(Permission, WorkosError),
    create_permission: fn(CreatePermission) -> Result(Permission, WorkosError),
    update_permission: fn(String, UpdatePermission) ->
      Result(Permission, WorkosError),
    delete_permission: fn(String) -> Result(Nil, WorkosError),
  )
}

pub type FgaManagement {
  FgaManagement(
    create_resource: fn(CreateFgaResource) -> Result(FgaResource, WorkosError),
    get_resource: fn(String, String) -> Result(FgaResource, WorkosError),
    list_resources: fn(
      option.Option(String),
      option.Option(String),
      option.Option(Int),
      option.Option(String),
    ) ->
      Result(FgaResourceList, WorkosError),
    update_resource: fn(UpdateFgaResource) -> Result(FgaResource, WorkosError),
    delete_resource: fn(String, String) -> Result(Nil, WorkosError),
    batch_write_resources: fn(BatchWriteFgaResources) ->
      Result(List(FgaResource), WorkosError),
    write_warrant: fn(WriteFgaWarrant) -> Result(String, WorkosError),
    batch_write_warrants: fn(List(WriteFgaWarrant)) ->
      Result(String, WorkosError),
    list_warrants: fn(
      option.Option(String),
      option.Option(String),
      option.Option(String),
      option.Option(String),
      option.Option(String),
      option.Option(String),
      option.Option(Int),
      option.Option(String),
    ) ->
      Result(FgaWarrantList, WorkosError),
    check: fn(CheckFgaInput) -> Result(FgaCheckResult, WorkosError),
    check_batch: fn(List(CheckFgaWarrant), option.Option(Bool)) ->
      Result(List(FgaCheckResult), WorkosError),
    query: fn(QueryFgaInput) -> Result(FgaQueryResultList, WorkosError),
  )
}

pub type Client {
  Client(
    user_management: UserManagement,
    org_management: OrgManagement,
    api_management: ApiManagement,
    feature_management: FeatureManagement,
    role_management: RoleManagement,
    permission_management: PermissionManagement,
    fga_management: FgaManagement,
  )
}

const default_redirect_uri = "http://localhost"

const default_cookie_secret = "wisp_workos_default_cookie_secret"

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
  use _ <- result.try(validate_api_key(api_key))
  Ok(Client(
    user_management: user_management(api_key),
    org_management: org_management(api_key),
    api_management: api_management(api_key),
    feature_management: feature_management(api_key),
    role_management: role_management(api_key),
    permission_management: permission_management(api_key),
    fga_management: fga_management(api_key),
  ))
}

pub fn organization_domain_input(
  domain: String,
  state: String,
) -> OrganizationDomainInput {
  OrganizationDomainInput(domain: domain, state: state)
}

pub fn create_user(email: String) -> CreateUser {
  CreateUser(
    email: email,
    password: option.None,
    password_hash: option.None,
    password_hash_type: option.None,
    first_name: option.None,
    last_name: option.None,
    email_verified: option.None,
    external_id: option.None,
  )
}

pub fn with_create_user_password(
  input: CreateUser,
  password: String,
) -> CreateUser {
  CreateUser(..input, password: option.Some(password))
}

pub fn with_create_user_password_hash(
  input: CreateUser,
  password_hash: String,
) -> CreateUser {
  CreateUser(..input, password_hash: option.Some(password_hash))
}

pub fn with_create_user_password_hash_type(
  input: CreateUser,
  password_hash_type: String,
) -> CreateUser {
  CreateUser(..input, password_hash_type: option.Some(password_hash_type))
}

pub fn with_create_user_first_name(
  input: CreateUser,
  first_name: String,
) -> CreateUser {
  CreateUser(..input, first_name: option.Some(first_name))
}

pub fn with_create_user_last_name(
  input: CreateUser,
  last_name: String,
) -> CreateUser {
  CreateUser(..input, last_name: option.Some(last_name))
}

pub fn with_create_user_email_verified(
  input: CreateUser,
  email_verified: Bool,
) -> CreateUser {
  CreateUser(..input, email_verified: option.Some(email_verified))
}

pub fn with_create_user_external_id(
  input: CreateUser,
  external_id: String,
) -> CreateUser {
  CreateUser(..input, external_id: option.Some(external_id))
}

pub fn build_create_user(input: CreateUser) -> CreateUser {
  input
}

pub fn update_user(user_id: String) -> UpdateUser {
  UpdateUser(
    user_id: user_id,
    email: option.None,
    first_name: option.None,
    last_name: option.None,
    email_verified: option.None,
    password: option.None,
    password_hash: option.None,
    password_hash_type: option.None,
    external_id: option.None,
    locale: option.None,
  )
}

pub fn with_update_user_email(input: UpdateUser, email: String) -> UpdateUser {
  UpdateUser(..input, email: option.Some(email))
}

pub fn with_update_user_first_name(
  input: UpdateUser,
  first_name: String,
) -> UpdateUser {
  UpdateUser(..input, first_name: option.Some(first_name))
}

pub fn with_update_user_last_name(
  input: UpdateUser,
  last_name: String,
) -> UpdateUser {
  UpdateUser(..input, last_name: option.Some(last_name))
}

pub fn with_update_user_email_verified(
  input: UpdateUser,
  email_verified: Bool,
) -> UpdateUser {
  UpdateUser(..input, email_verified: option.Some(email_verified))
}

pub fn with_update_user_password(
  input: UpdateUser,
  password: String,
) -> UpdateUser {
  UpdateUser(..input, password: option.Some(password))
}

pub fn with_update_user_password_hash(
  input: UpdateUser,
  password_hash: String,
) -> UpdateUser {
  UpdateUser(..input, password_hash: option.Some(password_hash))
}

pub fn with_update_user_password_hash_type(
  input: UpdateUser,
  password_hash_type: String,
) -> UpdateUser {
  UpdateUser(..input, password_hash_type: option.Some(password_hash_type))
}

pub fn with_update_user_external_id(
  input: UpdateUser,
  external_id: String,
) -> UpdateUser {
  UpdateUser(..input, external_id: option.Some(external_id))
}

pub fn with_update_user_locale(input: UpdateUser, locale: String) -> UpdateUser {
  UpdateUser(..input, locale: option.Some(locale))
}

pub fn build_update_user(input: UpdateUser) -> UpdateUser {
  input
}

pub fn list_users_input(
  email: option.Option(String),
  organization_id: option.Option(String),
) -> ListUsers {
  ListUsers(email: email, organization_id: organization_id)
}

pub fn create_organization(name: String) -> CreateOrganization {
  CreateOrganization(
    name: name,
    domain_data: option.None,
    external_id: option.None,
    metadata: option.None,
  )
}

pub fn with_create_organization_domain_data(
  input: CreateOrganization,
  domain_data: List(OrganizationDomainInput),
) -> CreateOrganization {
  CreateOrganization(..input, domain_data: option.Some(domain_data))
}

pub fn with_create_organization_external_id(
  input: CreateOrganization,
  external_id: String,
) -> CreateOrganization {
  CreateOrganization(..input, external_id: option.Some(external_id))
}

pub fn with_create_organization_metadata(
  input: CreateOrganization,
  metadata: json.Json,
) -> CreateOrganization {
  CreateOrganization(..input, metadata: option.Some(metadata))
}

pub fn build_create_organization(
  input: CreateOrganization,
) -> CreateOrganization {
  input
}

pub fn update_organization_builder(
  organization_id: String,
) -> UpdateOrganization {
  UpdateOrganization(
    organization_id: organization_id,
    name: option.None,
    domain_data: option.None,
    stripe_customer_id: option.None,
    external_id: option.None,
    metadata: option.None,
  )
}

pub fn with_update_organization_name(
  input: UpdateOrganization,
  name: String,
) -> UpdateOrganization {
  UpdateOrganization(..input, name: option.Some(name))
}

pub fn with_update_organization_domain_data(
  input: UpdateOrganization,
  domain_data: List(OrganizationDomainInput),
) -> UpdateOrganization {
  UpdateOrganization(..input, domain_data: option.Some(domain_data))
}

pub fn with_update_organization_stripe_customer_id(
  input: UpdateOrganization,
  stripe_customer_id: String,
) -> UpdateOrganization {
  UpdateOrganization(
    ..input,
    stripe_customer_id: option.Some(stripe_customer_id),
  )
}

pub fn with_update_organization_external_id(
  input: UpdateOrganization,
  external_id: String,
) -> UpdateOrganization {
  UpdateOrganization(..input, external_id: option.Some(external_id))
}

pub fn with_update_organization_metadata(
  input: UpdateOrganization,
  metadata: json.Json,
) -> UpdateOrganization {
  UpdateOrganization(..input, metadata: option.Some(metadata))
}

pub fn build_update_organization(
  input: UpdateOrganization,
) -> UpdateOrganization {
  input
}

pub fn create_api_key_for_organization_input(
  organization_id: String,
  name: String,
  permissions: option.Option(List(String)),
) -> CreateApiKeyForOrganization {
  CreateApiKeyForOrganization(
    organization_id: organization_id,
    name: name,
    permissions: permissions,
  )
}

pub fn create_role_input(
  slug: String,
  name: String,
  description: option.Option(String),
) -> CreateRole {
  CreateRole(slug: slug, name: name, description: description)
}

pub fn update_role_input(
  name: option.Option(String),
  description: option.Option(String),
) -> UpdateRole {
  UpdateRole(name: name, description: description)
}

pub fn create_permission_input(
  slug: String,
  name: String,
  description: option.Option(String),
) -> CreatePermission {
  CreatePermission(slug: slug, name: name, description: description)
}

pub fn update_permission_input(
  name: option.Option(String),
  description: option.Option(String),
) -> UpdatePermission {
  UpdatePermission(name: name, description: description)
}

pub fn fga_resource_input(
  resource_type: String,
  resource_id: String,
  meta: option.Option(json.Json),
) -> FgaResource {
  FgaResource(
    resource_type: resource_type,
    resource_id: resource_id,
    meta: meta,
  )
}

pub fn fga_subject_input(
  resource_type: String,
  resource_id: String,
  relation: option.Option(String),
) -> FgaSubject {
  FgaSubject(
    resource_type: resource_type,
    resource_id: resource_id,
    relation: relation,
  )
}

pub fn create_fga_resource_input(resource: FgaResource) -> CreateFgaResource {
  CreateFgaResource(resource: resource)
}

pub fn update_fga_resource_input(
  resource: FgaResource,
  meta: json.Json,
) -> UpdateFgaResource {
  UpdateFgaResource(resource: resource, meta: meta)
}

pub fn batch_write_fga_resources_input(
  op: String,
  resources: List(FgaResource),
) -> BatchWriteFgaResources {
  BatchWriteFgaResources(op: op, resources: resources)
}

pub fn write_fga_warrant_input(
  op: option.Option(String),
  resource: FgaResource,
  relation: String,
  subject: FgaSubject,
  policy: option.Option(String),
) -> WriteFgaWarrant {
  WriteFgaWarrant(
    op: op,
    resource: resource,
    relation: relation,
    subject: subject,
    policy: policy,
  )
}

pub fn check_fga_warrant_input(
  resource: FgaResource,
  relation: String,
  subject: FgaSubject,
  context: option.Option(json.Json),
) -> CheckFgaWarrant {
  CheckFgaWarrant(
    resource: resource,
    relation: relation,
    subject: subject,
    context: context,
  )
}

pub fn check_fga_input(
  op: option.Option(String),
  checks: List(CheckFgaWarrant),
  debug: option.Option(Bool),
) -> CheckFgaInput {
  CheckFgaInput(op: op, checks: checks, debug: debug)
}

pub fn query_fga_input(
  q: String,
  context: option.Option(json.Json),
  limit: option.Option(Int),
  after: option.Option(String),
) -> QueryFgaInput {
  QueryFgaInput(q: q, context: context, limit: limit, after: after)
}

pub fn authenticate_with_code_input(
  client_id: String,
  code: String,
  code_verifier: option.Option(String),
  invitation_token: option.Option(String),
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithCode {
  AuthenticateWithCode(
    client_id: client_id,
    code: code,
    code_verifier: code_verifier,
    invitation_token: invitation_token,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_email_verification_input(
  client_id: String,
  code: String,
  pending_authentication_token: String,
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithEmailVerification {
  AuthenticateWithEmailVerification(
    client_id: client_id,
    code: code,
    pending_authentication_token: pending_authentication_token,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_magic_auth_input(
  client_id: String,
  code: String,
  email: String,
  invitation_token: option.Option(String),
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithMagicAuth {
  AuthenticateWithMagicAuth(
    client_id: client_id,
    code: code,
    email: email,
    invitation_token: invitation_token,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_organization_selection_input(
  client_id: String,
  pending_authentication_token: String,
  organization_id: String,
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithOrganizationSelection {
  AuthenticateWithOrganizationSelection(
    client_id: client_id,
    pending_authentication_token: pending_authentication_token,
    organization_id: organization_id,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_password_input(
  client_id: String,
  email: String,
  password: String,
  invitation_token: option.Option(String),
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithPassword {
  AuthenticateWithPassword(
    client_id: client_id,
    email: email,
    password: password,
    invitation_token: invitation_token,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_refresh_token_input(
  client_id: String,
  refresh_token: String,
  organization_id: option.Option(String),
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithRefreshToken {
  AuthenticateWithRefreshToken(
    client_id: client_id,
    refresh_token: refresh_token,
    organization_id: organization_id,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn authenticate_with_totp_input(
  client_id: String,
  code: String,
  authentication_challenge_id: String,
  pending_authentication_token: String,
  ip_address: option.Option(String),
  user_agent: option.Option(String),
) -> AuthenticateWithTotp {
  AuthenticateWithTotp(
    client_id: client_id,
    code: code,
    authentication_challenge_id: authentication_challenge_id,
    pending_authentication_token: pending_authentication_token,
    ip_address: ip_address,
    user_agent: user_agent,
  )
}

pub fn send_invitation_input(
  email: String,
  organization_id: option.Option(String),
  expires_in_days: option.Option(Int),
  inviter_user_id: option.Option(String),
  role_slug: option.Option(String),
  locale: option.Option(String),
) -> SendInvitation {
  SendInvitation(
    email: email,
    organization_id: organization_id,
    expires_in_days: expires_in_days,
    inviter_user_id: inviter_user_id,
    role_slug: role_slug,
    locale: locale,
  )
}

pub fn list_invitations_input(
  email: option.Option(String),
  organization_id: option.Option(String),
) -> ListInvitations {
  ListInvitations(email: email, organization_id: organization_id)
}

pub fn resend_invitation_input(
  invitation_id: String,
  locale: option.Option(String),
) -> ResendInvitation {
  ResendInvitation(invitation_id: invitation_id, locale: locale)
}

pub fn authorization_url_input(
  client_id: String,
  redirect_url: String,
  state: String,
) -> AuthorizationUrlInput {
  AuthorizationUrlInput(
    client_id: client_id,
    redirect_url: redirect_url,
    state: state,
  )
}

pub fn exchange_code_for_session_input(
  client_id: String,
  code: String,
  code_verifier: option.Option(String),
  now_unix_seconds: Int,
) -> ExchangeCodeForSession {
  ExchangeCodeForSession(
    client_id: client_id,
    code: code,
    code_verifier: code_verifier,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn exchange_refresh_token_for_session_input(
  client_id: String,
  refresh_token: String,
  now_unix_seconds: Int,
) -> ExchangeRefreshTokenForSession {
  ExchangeRefreshTokenForSession(
    client_id: client_id,
    refresh_token: refresh_token,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn verify_access_token_input(
  client_id: String,
  token: String,
  now_unix_seconds: Int,
) -> VerifyAccessTokenInput {
  VerifyAccessTokenInput(
    client_id: client_id,
    token: token,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn authenticate_request_input(
  client_id: String,
  headers: List(#(String, String)),
  now_unix_seconds: Int,
) -> AuthenticateRequestInput {
  AuthenticateRequestInput(
    client_id: client_id,
    headers: headers,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn get_logout_url_input(
  session_id: String,
  return_to: option.Option(String),
) -> GetLogoutUrl {
  GetLogoutUrl(session_id: session_id, return_to: return_to)
}

pub fn get_logout_url_from_session_cookie_input(
  client_id: String,
  session_cookie: String,
  now_unix_seconds: Int,
  return_to: option.Option(String),
) -> GetLogoutUrlFromSessionCookie {
  GetLogoutUrlFromSessionCookie(
    client_id: client_id,
    session_cookie: session_cookie,
    now_unix_seconds: now_unix_seconds,
    return_to: return_to,
  )
}

pub fn load_sealed_session_input(
  client_id: String,
  session_data: String,
  cookie_password: String,
  now_unix_seconds: Int,
) -> LoadSealedSession {
  LoadSealedSession(
    client_id: client_id,
    session_data: session_data,
    cookie_password: cookie_password,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn refresh_sealed_session_input(
  client_id: String,
  session_data: String,
  cookie_password: String,
  now_unix_seconds: Int,
) -> RefreshSealedSession {
  RefreshSealedSession(
    client_id: client_id,
    session_data: session_data,
    cookie_password: cookie_password,
    now_unix_seconds: now_unix_seconds,
  )
}

pub fn get_logout_url_from_sealed_session_input(
  client_id: String,
  session_data: String,
  cookie_password: String,
  now_unix_seconds: Int,
  return_to: option.Option(String),
) -> GetLogoutUrlFromSealedSession {
  GetLogoutUrlFromSealedSession(
    client_id: client_id,
    session_data: session_data,
    cookie_password: cookie_password,
    now_unix_seconds: now_unix_seconds,
    return_to: return_to,
  )
}

fn user_management(api_key: String) -> UserManagement {
  UserManagement(
    authenticate_with_code: fn(input: AuthenticateWithCode) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_code(cfg, input)
    },
    authenticate_with_email_verification: fn(
      input: AuthenticateWithEmailVerification,
    ) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_email_verification(cfg, input)
    },
    authenticate_with_magic_auth: fn(input: AuthenticateWithMagicAuth) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_magic_auth(cfg, input)
    },
    authenticate_with_organization_selection: fn(
      input: AuthenticateWithOrganizationSelection,
    ) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_organization_selection(cfg, input)
    },
    authenticate_with_password: fn(input: AuthenticateWithPassword) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_password(cfg, input)
    },
    authenticate_with_refresh_token: fn(input: AuthenticateWithRefreshToken) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_refresh_token(cfg, input)
    },
    authenticate_with_totp: fn(input: AuthenticateWithTotp) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      authentication.authenticate_with_totp(cfg, input)
    },
    send_invitation: fn(input: SendInvitation) {
      use cfg <- result.try(config_for(api_key, option.None))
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
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.get_by_id(cfg, invitation_id)
    },
    find_invitation_by_token: fn(invitation_token: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.find_by_token(cfg, invitation_token)
    },
    list_invitations: fn(input: ListInvitations) {
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.list(cfg, input.email, input.organization_id)
    },
    accept_invitation: fn(invitation_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.accept(cfg, invitation_id)
    },
    resend_invitation: fn(input: ResendInvitation) {
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.resend(cfg, input.invitation_id, input.locale)
    },
    revoke_invitation: fn(invitation_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      invitation.revoke(cfg, invitation_id)
    },
    authorization_url: fn(input: AuthorizationUrlInput) {
      session.authorization_url(
        config_for_unchecked(api_key, option.Some(input.client_id)),
        input.redirect_url,
        input.state,
      )
    },
    exchange_code_for_session: fn(input: ExchangeCodeForSession) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.exchange_code_for_session(
        cfg,
        input.code,
        input.code_verifier,
        input.now_unix_seconds,
      )
    },
    exchange_refresh_token_for_session: fn(
      input: ExchangeRefreshTokenForSession,
    ) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.exchange_refresh_token_for_session(
        cfg,
        input.refresh_token,
        input.now_unix_seconds,
      )
    },
    verify_access_token: fn(input: VerifyAccessTokenInput) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      jwt.verify_access_token(cfg, input.token, input.now_unix_seconds)
    },
    authenticate_request: fn(input: AuthenticateRequestInput) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.authenticate_request(cfg, input.headers, input.now_unix_seconds)
    },
    require_permission: session.require_permission,
    require_organization: session.require_organization,
    now_unix_seconds: session.now_unix_seconds,
    get_logout_url: fn(input: GetLogoutUrl) {
      session.get_logout_url(config_for_unchecked(api_key, option.None), input)
    },
    get_logout_url_from_session_cookie: fn(input: GetLogoutUrlFromSessionCookie) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.get_logout_url_from_session_cookie(cfg, input)
    },
    load_sealed_session: fn(input: LoadSealedSession) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.load_sealed_session(cfg, input)
    },
    authenticate_sealed_session: fn(input: LoadSealedSession) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.authenticate_sealed_session(cfg, input)
    },
    refresh_sealed_session: fn(input: RefreshSealedSession) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.refresh_sealed_session(cfg, input)
    },
    get_logout_url_from_sealed_session: fn(input: GetLogoutUrlFromSealedSession) {
      use cfg <- result.try(config_for(api_key, option.Some(input.client_id)))
      session.get_logout_url_from_sealed_session(cfg, input)
    },
    create_user: fn(input: CreateUser) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.create(cfg, input)
    },
    delete_user: fn(user_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.delete_by_id(cfg, user_id)
    },
    get_user_by_external_id: fn(external_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.get_by_external_id(cfg, external_id)
    },
    get_user: fn(user_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.get_by_id(cfg, user_id)
    },
    list_users: fn(input: ListUsers) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.list(cfg, input)
    },
    update_user: fn(input: UpdateUser) {
      use cfg <- result.try(config_for(api_key, option.None))
      user.update(cfg, input)
    },
  )
}

fn org_management(api_key: String) -> OrgManagement {
  OrgManagement(
    create_organization: fn(input: CreateOrganization) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.create(cfg, input)
    },
    delete_organization: fn(organization_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.delete_by_id(cfg, organization_id)
    },
    get_organization_by_external_id: fn(external_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.get_by_external_id(cfg, external_id)
    },
    get_organization: fn(organization_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.get_by_id(cfg, organization_id)
    },
    list_organizations: fn(domains: option.Option(List(String))) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.list(cfg, domains)
    },
    update_organization: fn(input: UpdateOrganization) {
      use cfg <- result.try(config_for(api_key, option.None))
      organization.update(cfg, input)
    },
  )
}

fn api_management(api_key: String) -> ApiManagement {
  ApiManagement(
    create_api_key_for_organization: fn(input: CreateApiKeyForOrganization) {
      use cfg <- result.try(config_for(api_key, option.None))
      api_key.create_for_organization(cfg, input)
    },
    list_api_keys_for_organization: fn(organization_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      api_key.list_for_organization(cfg, organization_id)
    },
    delete_api_key: fn(api_key_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      api_key.delete_by_id(cfg, api_key_id)
    },
    validate_api_key: fn(value: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      api_key.validate(cfg, value)
    },
  )
}

fn feature_management(api_key: String) -> FeatureManagement {
  FeatureManagement(
    list_feature_flags: fn() {
      use cfg <- result.try(config_for(api_key, option.None))
      feature_flag.list(cfg)
    },
    get_feature_flag: fn(slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      feature_flag.get_by_slug(cfg, slug)
    },
    enable_feature_flag: fn(slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      feature_flag.enable(cfg, slug)
    },
    disable_feature_flag: fn(slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      feature_flag.disable(cfg, slug)
    },
  )
}

fn role_management(api_key: String) -> RoleManagement {
  RoleManagement(
    list_environment_roles: fn() {
      use cfg <- result.try(config_for(api_key, option.None))
      role.list_environment(cfg)
    },
    get_environment_role: fn(role_slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.get_environment_by_slug(cfg, role_slug)
    },
    create_environment_role: fn(input: CreateRole) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.create_environment(cfg, input)
    },
    update_environment_role: fn(role_slug: String, input: UpdateRole) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.update_environment(cfg, role_slug, input)
    },
    set_environment_role_permissions: fn(
      role_slug: String,
      permissions: List(String),
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.set_environment_permissions(cfg, role_slug, permissions)
    },
    add_environment_role_permission: fn(
      role_slug: String,
      permission_slug: String,
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.add_environment_permission(cfg, role_slug, permission_slug)
    },
    list_organization_roles: fn(organization_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.list_organization(cfg, organization_id)
    },
    get_organization_role: fn(organization_id: String, role_slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.get_organization_by_slug(cfg, organization_id, role_slug)
    },
    create_organization_role: fn(organization_id: String, input: CreateRole) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.create_organization(cfg, organization_id, input)
    },
    update_organization_role: fn(
      organization_id: String,
      role_slug: String,
      input: UpdateRole,
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.update_organization(cfg, organization_id, role_slug, input)
    },
    delete_organization_role: fn(organization_id: String, role_slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.delete_organization(cfg, organization_id, role_slug)
    },
    set_organization_role_permissions: fn(
      organization_id: String,
      role_slug: String,
      permissions: List(String),
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.set_organization_permissions(
        cfg,
        organization_id,
        role_slug,
        permissions,
      )
    },
    add_organization_role_permission: fn(
      organization_id: String,
      role_slug: String,
      permission_slug: String,
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.add_organization_permission(
        cfg,
        organization_id,
        role_slug,
        permission_slug,
      )
    },
    remove_organization_role_permission: fn(
      organization_id: String,
      role_slug: String,
      permission_slug: String,
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      role.remove_organization_permission(
        cfg,
        organization_id,
        role_slug,
        permission_slug,
      )
    },
  )
}

fn permission_management(api_key: String) -> PermissionManagement {
  PermissionManagement(
    list_permissions: fn() {
      use cfg <- result.try(config_for(api_key, option.None))
      permission.list(cfg)
    },
    get_permission: fn(permission_slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      permission.get_by_slug(cfg, permission_slug)
    },
    create_permission: fn(input: CreatePermission) {
      use cfg <- result.try(config_for(api_key, option.None))
      permission.create(cfg, input)
    },
    update_permission: fn(permission_slug: String, input: UpdatePermission) {
      use cfg <- result.try(config_for(api_key, option.None))
      permission.update(cfg, permission_slug, input)
    },
    delete_permission: fn(permission_slug: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      permission.delete(cfg, permission_slug)
    },
  )
}

fn fga_management(api_key: String) -> FgaManagement {
  FgaManagement(
    create_resource: fn(input: CreateFgaResource) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.create_resource(cfg, input)
    },
    get_resource: fn(resource_type: String, resource_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.get_resource(cfg, resource_type, resource_id)
    },
    list_resources: fn(
      resource_type: option.Option(String),
      search: option.Option(String),
      limit: option.Option(Int),
      after: option.Option(String),
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.list_resources(cfg, resource_type, search, limit, after)
    },
    update_resource: fn(input: UpdateFgaResource) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.update_resource(cfg, input)
    },
    delete_resource: fn(resource_type: String, resource_id: String) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.delete_resource(cfg, resource_type, resource_id)
    },
    batch_write_resources: fn(input: BatchWriteFgaResources) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.batch_write_resources(cfg, input)
    },
    write_warrant: fn(input: WriteFgaWarrant) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.write_warrant(cfg, input)
    },
    batch_write_warrants: fn(inputs: List(WriteFgaWarrant)) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.batch_write_warrants(cfg, inputs)
    },
    list_warrants: fn(
      resource_type: option.Option(String),
      resource_id: option.Option(String),
      relation: option.Option(String),
      subject_type: option.Option(String),
      subject_id: option.Option(String),
      subject_relation: option.Option(String),
      limit: option.Option(Int),
      after: option.Option(String),
    ) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.list_warrants(
        cfg,
        resource_type,
        resource_id,
        relation,
        subject_type,
        subject_id,
        subject_relation,
        limit,
        after,
      )
    },
    check: fn(input: CheckFgaInput) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.check(cfg, input)
    },
    check_batch: fn(checks: List(CheckFgaWarrant), debug: option.Option(Bool)) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.check_batch(cfg, checks, debug)
    },
    query: fn(input: QueryFgaInput) {
      use cfg <- result.try(config_for(api_key, option.None))
      fga.query(cfg, input)
    },
  )
}

fn config_for(
  api_key: String,
  client_id: option.Option(String),
) -> Result(config.Config, WorkosError) {
  case client_id {
    option.Some(client_id) ->
      config.new(
        client_id: client_id,
        api_key: api_key,
        redirect_uri: default_redirect_uri,
        cookie_secret: default_cookie_secret,
      )
      |> result.map(config.with_cookie_secure(_, False))
      |> result.map_error(fn(err) { ConfigError(string.inspect(err)) })
    option.None -> Ok(config_for_unchecked(api_key, option.None))
  }
}

fn config_for_unchecked(
  api_key: String,
  client_id: option.Option(String),
) -> config.Config {
  let resolved_client_id = case client_id {
    option.Some(value) -> value
    option.None -> ""
  }
  config.Config(
    client_id: resolved_client_id,
    api_key: api_key,
    redirect_uri: default_redirect_uri,
    api_base_url: "https://api.workos.com",
    authorize_path: "/user_management/authorize",
    authenticate_path: "/user_management/authenticate",
    jwks_base_url: "https://api.workos.com",
    cookie_name: "__workos_session",
    cookie_secret: default_cookie_secret,
    cookie_secure: False,
    cookie_same_site: cookie.Lax,
    cookie_domain: option.None,
    cookie_path: "/",
    cookie_max_age_seconds: 60 * 60 * 24,
    scope: option.None,
    jwt_issuer: "https://api.workos.com/",
    jwt_audience: resolved_client_id,
  )
}

fn validate_api_key(api_key: String) -> Result(Nil, WorkosError) {
  case string.trim(api_key) == "" {
    True -> Error(ConfigError("MissingRequiredField(\"api_key\")"))
    False -> Ok(Nil)
  }
}
