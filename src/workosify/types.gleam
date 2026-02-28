import gleam/option.{type Option}
import gleam/json

pub type WorkosError {
  ConfigError(detail: String)
  HttpError(detail: String)
  DecodeError(detail: String)
  SessionError(detail: String)
  JwtError(detail: String)
  AuthenticationError(detail: String)
  AuthorizationError(detail: String)
}

pub type AuthCodeExchange {
  AuthCodeExchange(
    code: String,
    code_verifier: Option(String),
  )
}

pub type User {
  User(
    id: String,
    email: Option(String),
    first_name: Option(String),
    last_name: Option(String),
  )
}

pub type Organization {
  Organization(
    id: String,
    name: Option(String),
    slug: Option(String),
  )
}

pub type OrganizationMembership {
  OrganizationMembership(
    id: String,
    user_id: String,
    organization_id: String,
    organization_name: Option(String),
    role: Option(String),
    roles: List(String),
    status: String,
  )
}

pub type TokenResponse {
  TokenResponse(
    access_token: String,
    refresh_token: Option(String),
    session_token: Option(String),
    token_type: Option(String),
    expires_in: Option(Int),
    user: Option(User),
    organization: Option(Organization),
  )
}

pub type SessionData {
  SessionData(
    access_token: String,
    refresh_token: Option(String),
    expires_at: Int,
    user: Option(User),
    organization: Option(Organization),
  )
}

pub type ExchangeCodeForSession {
  ExchangeCodeForSession(
    client_id: String,
    code: String,
    code_verifier: Option(String),
    now_unix_seconds: Int,
  )
}

pub type ExchangeRefreshTokenForSession {
  ExchangeRefreshTokenForSession(
    client_id: String,
    refresh_token: String,
    now_unix_seconds: Int,
  )
}

pub type GetLogoutUrl {
  GetLogoutUrl(
    session_id: String,
    return_to: Option(String),
  )
}

pub type GetLogoutUrlFromSessionCookie {
  GetLogoutUrlFromSessionCookie(
    client_id: String,
    session_cookie: String,
    now_unix_seconds: Int,
    return_to: Option(String),
  )
}

pub type LoadSealedSession {
  LoadSealedSession(
    client_id: String,
    session_data: String,
    cookie_password: String,
    now_unix_seconds: Int,
  )
}

pub type RefreshSealedSession {
  RefreshSealedSession(
    client_id: String,
    session_data: String,
    cookie_password: String,
    now_unix_seconds: Int,
  )
}

pub type GetLogoutUrlFromSealedSession {
  GetLogoutUrlFromSealedSession(
    client_id: String,
    session_data: String,
    cookie_password: String,
    now_unix_seconds: Int,
    return_to: Option(String),
  )
}

pub type SealedSessionRefreshResult {
  SealedSessionRefreshResult(
    session: SessionData,
    sealed_session: String,
  )
}

pub type AuthorizationUrlInput {
  AuthorizationUrlInput(
    client_id: String,
    redirect_url: String,
    state: String,
  )
}

pub type VerifyAccessTokenInput {
  VerifyAccessTokenInput(
    client_id: String,
    token: String,
    now_unix_seconds: Int,
  )
}

pub type AuthenticateRequestInput {
  AuthenticateRequestInput(
    client_id: String,
    headers: List(#(String, String)),
    now_unix_seconds: Int,
  )
}

pub type JwtClaims {
  JwtClaims(
    sub: String,
    sid: String,
    iss: String,
    exp: Int,
    iat: Option(Int),
    jti: Option(String),
    act_sub: Option(String),
    org_id: Option(String),
    role: Option(String),
    roles: List(String),
    permissions: List(String),
    entitlements: List(String),
  )
}

pub type Invitation {
  Invitation(
    id: String,
    email: String,
    state: String,
    accepted_at: Option(String),
    revoked_at: Option(String),
    expires_at: String,
    token: String,
    accept_invitation_url: String,
    organization_id: Option(String),
    inviter_user_id: Option(String),
    accepted_user_id: Option(String),
    created_at: String,
    updated_at: String,
  )
}

pub type InvitationList {
  InvitationList(
    data: List(Invitation),
    before: Option(String),
    after: Option(String),
  )
}

pub type SendInvitation {
  SendInvitation(
    email: String,
    organization_id: Option(String),
    expires_in_days: Option(Int),
    inviter_user_id: Option(String),
    role_slug: Option(String),
    locale: Option(String),
  )
}

pub type ListInvitations {
  ListInvitations(
    email: Option(String),
    organization_id: Option(String),
  )
}

pub type ResendInvitation {
  ResendInvitation(
    invitation_id: String,
    locale: Option(String),
  )
}

pub type ApiKeyOwner {
  ApiKeyOwner(
    owner_type: String,
    id: String,
  )
}

pub type ApiKey {
  ApiKey(
    id: String,
    owner: ApiKeyOwner,
    name: String,
    value: Option(String),
    obfuscated_value: String,
    permissions: List(String),
    created_at: String,
    updated_at: String,
    last_used_at: Option(String),
  )
}

pub type ApiKeyList {
  ApiKeyList(
    data: List(ApiKey),
    before: Option(String),
    after: Option(String),
  )
}

pub type CreateApiKeyForOrganization {
  CreateApiKeyForOrganization(
    organization_id: String,
    name: String,
    permissions: Option(List(String)),
  )
}

pub type FeatureFlag {
  FeatureFlag(
    id: String,
    name: String,
    slug: String,
    description: Option(String),
    tags: List(String),
    enabled: Bool,
    default_value: Bool,
    created_at: String,
    updated_at: String,
  )
}

pub type FeatureFlagList {
  FeatureFlagList(
    data: List(FeatureFlag),
    before: Option(String),
    after: Option(String),
  )
}

pub type Role {
  Role(
    id: String,
    slug: String,
    name: String,
    description: Option(String),
    role_type: String,
    permissions: List(String),
    created_at: String,
    updated_at: String,
  )
}

pub type RoleList {
  RoleList(
    data: List(Role),
    before: Option(String),
    after: Option(String),
  )
}

pub type CreateRole {
  CreateRole(
    slug: String,
    name: String,
    description: Option(String),
  )
}

pub type UpdateRole {
  UpdateRole(
    name: Option(String),
    description: Option(String),
  )
}

pub type Permission {
  Permission(
    id: String,
    slug: String,
    name: String,
    description: Option(String),
    system: Bool,
    created_at: String,
    updated_at: String,
  )
}

pub type PermissionList {
  PermissionList(
    data: List(Permission),
    before: Option(String),
    after: Option(String),
  )
}

pub type CreatePermission {
  CreatePermission(
    slug: String,
    name: String,
    description: Option(String),
  )
}

pub type UpdatePermission {
  UpdatePermission(
    name: Option(String),
    description: Option(String),
  )
}

pub type FgaResource {
  FgaResource(
    resource_type: String,
    resource_id: String,
    meta: Option(json.Json),
  )
}

pub type FgaResourceList {
  FgaResourceList(
    data: List(FgaResource),
    before: Option(String),
    after: Option(String),
  )
}

pub type FgaSubject {
  FgaSubject(
    resource_type: String,
    resource_id: String,
    relation: Option(String),
  )
}

pub type FgaWarrant {
  FgaWarrant(
    resource_type: String,
    resource_id: String,
    relation: String,
    subject: FgaSubject,
    policy: Option(String),
  )
}

pub type FgaWarrantList {
  FgaWarrantList(
    data: List(FgaWarrant),
    before: Option(String),
    after: Option(String),
  )
}

pub type CreateFgaResource {
  CreateFgaResource(
    resource: FgaResource,
  )
}

pub type UpdateFgaResource {
  UpdateFgaResource(
    resource: FgaResource,
    meta: json.Json,
  )
}

pub type BatchWriteFgaResources {
  BatchWriteFgaResources(
    op: String,
    resources: List(FgaResource),
  )
}

pub type WriteFgaWarrant {
  WriteFgaWarrant(
    op: Option(String),
    resource: FgaResource,
    relation: String,
    subject: FgaSubject,
    policy: Option(String),
  )
}

pub type CheckFgaWarrant {
  CheckFgaWarrant(
    resource: FgaResource,
    relation: String,
    subject: FgaSubject,
    context: Option(json.Json),
  )
}

pub type CheckFgaInput {
  CheckFgaInput(
    op: Option(String),
    checks: List(CheckFgaWarrant),
    debug: Option(Bool),
  )
}

pub type FgaCheckResult {
  FgaCheckResult(
    result: String,
    is_implicit: Bool,
    warrant_token: String,
  )
}

pub type QueryFgaInput {
  QueryFgaInput(
    q: String,
    context: Option(json.Json),
    limit: Option(Int),
    after: Option(String),
  )
}

pub type FgaQueryResult {
  FgaQueryResult(
    resource_type: String,
    resource_id: String,
    relation: String,
    warrant: FgaWarrant,
    is_implicit: Bool,
    meta: Option(json.Json),
  )
}

pub type FgaQueryResultList {
  FgaQueryResultList(
    data: List(FgaQueryResult),
    before: Option(String),
    after: Option(String),
  )
}

pub type ManagedUser {
  ManagedUser(
    id: String,
    email: String,
    first_name: Option(String),
    last_name: Option(String),
    email_verified: Bool,
    profile_picture_url: Option(String),
    last_sign_in_at: Option(String),
    external_id: Option(String),
    locale: Option(String),
    created_at: String,
    updated_at: String,
  )
}

pub type ManagedUserList {
  ManagedUserList(
    data: List(ManagedUser),
    before: Option(String),
    after: Option(String),
  )
}

pub type Impersonator {
  Impersonator(
    email: Option(String),
    reason: Option(String),
  )
}

pub type AuthenticationResponse {
  AuthenticationResponse(
    user: ManagedUser,
    organization_id: Option(String),
    access_token: Option(String),
    refresh_token: Option(String),
    authentication_method: Option(String),
    impersonator: Option(Impersonator),
  )
}

pub type CreateUser {
  CreateUser(
    email: String,
    password: Option(String),
    password_hash: Option(String),
    password_hash_type: Option(String),
    first_name: Option(String),
    last_name: Option(String),
    email_verified: Option(Bool),
    external_id: Option(String),
  )
}

pub type UpdateUser {
  UpdateUser(
    user_id: String,
    email: Option(String),
    first_name: Option(String),
    last_name: Option(String),
    email_verified: Option(Bool),
    password: Option(String),
    password_hash: Option(String),
    password_hash_type: Option(String),
    external_id: Option(String),
    locale: Option(String),
  )
}

pub type ListUsers {
  ListUsers(
    email: Option(String),
    organization_id: Option(String),
  )
}

pub type AuthenticateWithCode {
  AuthenticateWithCode(
    client_id: String,
    code: String,
    code_verifier: Option(String),
    invitation_token: Option(String),
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithEmailVerification {
  AuthenticateWithEmailVerification(
    client_id: String,
    code: String,
    pending_authentication_token: String,
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithMagicAuth {
  AuthenticateWithMagicAuth(
    client_id: String,
    code: String,
    email: String,
    invitation_token: Option(String),
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithOrganizationSelection {
  AuthenticateWithOrganizationSelection(
    client_id: String,
    pending_authentication_token: String,
    organization_id: String,
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithPassword {
  AuthenticateWithPassword(
    client_id: String,
    email: String,
    password: String,
    invitation_token: Option(String),
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithRefreshToken {
  AuthenticateWithRefreshToken(
    client_id: String,
    refresh_token: String,
    organization_id: Option(String),
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type AuthenticateWithTotp {
  AuthenticateWithTotp(
    client_id: String,
    code: String,
    authentication_challenge_id: String,
    pending_authentication_token: String,
    ip_address: Option(String),
    user_agent: Option(String),
  )
}

pub type OrganizationDomain {
  OrganizationDomain(
    id: String,
    domain: String,
    organization_id: Option(String),
    state: Option(String),
    verification_strategy: Option(String),
    verification_token: Option(String),
  )
}

pub type OrganizationDomainInput {
  OrganizationDomainInput(
    domain: String,
    state: String,
  )
}

pub type CreateOrganization {
  CreateOrganization(
    name: String,
    domain_data: Option(List(OrganizationDomainInput)),
    external_id: Option(String),
    metadata: Option(json.Json),
  )
}

pub type UpdateOrganization {
  UpdateOrganization(
    organization_id: String,
    name: Option(String),
    domain_data: Option(List(OrganizationDomainInput)),
    stripe_customer_id: Option(String),
    external_id: Option(String),
    metadata: Option(json.Json),
  )
}

pub type ManagedOrganization {
  ManagedOrganization(
    id: String,
    name: String,
    allow_profiles_outside_organization: Option(Bool),
    created_at: String,
    updated_at: String,
    domains: List(OrganizationDomain),
    stripe_customer_id: Option(String),
    external_id: Option(String),
  )
}

pub type ManagedOrganizationList {
  ManagedOrganizationList(
    data: List(ManagedOrganization),
    before: Option(String),
    after: Option(String),
  )
}
