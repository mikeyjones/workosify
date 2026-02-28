import gleam/option.{type Option}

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
