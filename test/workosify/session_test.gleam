import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/time/timestamp
import gose/jwa
import gose/jwk
import gose/jwt as gose_jwt
import workosify/config
import workosify/cookie
import workosify/jwt
import workosify/session
import workosify/types

pub fn config_validation_test() {
  let result =
    config.new(
      client_id: "",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )

  let assert Error(config.MissingRequiredField("client_id")) = result
}

pub fn session_cookie_roundtrip_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )
    |> result.map(config.with_cookie_secure(_, False))

  let source =
    types.SessionData(
      access_token: "access-token",
      refresh_token: option.Some("refresh-token"),
      expires_at: 1_900_000_000,
      user: option.None,
      organization: option.None,
    )

  let signed_cookie = cookie.encode_session_cookie_value(config, source)
  let assert Ok(decoded) =
    cookie.decode_session_cookie_value(config, signed_cookie, 1_800_000_000)

  assert decoded.access_token == source.access_token
  assert decoded.refresh_token == source.refresh_token
  assert decoded.expires_at == source.expires_at
}

pub fn session_cookie_expiry_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )

  let source =
    types.SessionData(
      access_token: "access-token",
      refresh_token: option.None,
      expires_at: 100,
      user: option.None,
      organization: option.None,
    )

  let signed_cookie = cookie.encode_session_cookie_value(config, source)
  let result = cookie.decode_session_cookie_value(config, signed_cookie, 101)

  case result {
    Error(types.SessionError(_)) -> Nil
    _ -> panic as "Expected expired session cookie error"
  }
}

pub fn load_sealed_session_returns_session_data_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "ignored-by-helper",
    )

  let source =
    types.SessionData(
      access_token: "access-token",
      refresh_token: option.Some("refresh-token"),
      expires_at: 1_900_000_000,
      user: option.None,
      organization: option.None,
    )

  let cookie_config = config.Config(..config, cookie_secret: "super-secret")
  let sealed = cookie.encode_session_cookie_value(cookie_config, source)

  let assert Ok(decoded) =
    session.load_sealed_session(
      config,
      types.LoadSealedSession(
        client_id: "client_123",
        session_data: sealed,
        cookie_password: "super-secret",
        now_unix_seconds: 1_800_000_000,
      ),
    )

  assert decoded.access_token == source.access_token
  assert decoded.refresh_token == source.refresh_token
}

pub fn refresh_sealed_session_requires_refresh_token_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "ignored-by-helper",
    )

  let source =
    types.SessionData(
      access_token: "access-token",
      refresh_token: option.None,
      expires_at: 1_900_000_000,
      user: option.None,
      organization: option.None,
    )

  let cookie_config = config.Config(..config, cookie_secret: "super-secret")
  let sealed = cookie.encode_session_cookie_value(cookie_config, source)

  let result =
    session.refresh_sealed_session(
      config,
      types.RefreshSealedSession(
        client_id: "client_123",
        session_data: sealed,
        cookie_password: "super-secret",
        now_unix_seconds: 1_800_000_000,
      ),
    )

  case result {
    Error(types.SessionError(_)) -> Nil
    _ -> panic as "Expected missing refresh token session error"
  }
}

pub fn authorization_url_contains_core_params_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )

  let url =
    session.authorization_url(
      config,
      "http://localhost:8000/callback",
      "state_abc",
    )

  assert string.contains(url, "client_id=client_123")
  assert string.contains(url, "response_type=code")
  assert string.contains(url, "provider=authkit")
  assert string.contains(url, "state=state_abc")
  assert !string.contains(url, "nonce=nonce_xyz")
}

pub fn authorization_url_includes_scope_when_configured_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )
    |> result.map(config.with_scope(_, option.Some("openid profile email")))

  let url =
    session.authorization_url(
      config,
      "http://localhost:8000/callback",
      "state_abc",
    )

  assert string.contains(url, "scope=openid%20profile%20email")
}

pub fn get_logout_url_contains_required_params_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )

  let url =
    session.get_logout_url(
      config,
      types.GetLogoutUrl(
        session_id: "session_01HQAG1HENBZMAZD82YRXDFC0B",
        return_to: option.Some("https://your-app.com/signed-out"),
      ),
    )

  assert string.contains(url, "/user_management/sessions/logout?")
  assert string.contains(url, "session_id=session_01HQAG1HENBZMAZD82YRXDFC0B")
  assert string.contains(
    url,
    "return_to=https%3A%2F%2Fyour-app.com%2Fsigned-out",
  )
}

pub fn jwt_authentication_accepts_valid_token_test() {
  let assert Ok(config) = demo_config()
  let sign_key = test_signing_key()
  let token =
    signed_token(
      sign_key: sign_key,
      issuer: config.jwt_issuer,
      audience: config.jwt_audience,
      permissions: ["read:protected_resource"],
      exp: session.now_unix_seconds() + 600,
    )
  let keys = [sign_key]

  let assert Ok(claims) =
    jwt.verify_access_token_with_keys(
      config,
      token,
      keys,
      session.now_unix_seconds(),
    )

  assert claims.sub == "user_123"
  assert claims.jti == option.None
  assert claims.act_sub == option.Some("admin@foocorp.com")
  assert list.contains(claims.roles, "member")
  assert list.contains(claims.permissions, "read:protected_resource")
  assert list.contains(claims.entitlements, "audit-logs")
}

pub fn jwt_authentication_rejects_invalid_issuer_test() {
  let assert Ok(config) = demo_config()
  let sign_key = test_signing_key()
  let token =
    signed_token(
      sign_key: sign_key,
      issuer: "https://invalid-issuer.example.com/",
      audience: config.jwt_audience,
      permissions: ["read:protected_resource"],
      exp: session.now_unix_seconds() + 600,
    )
  let keys = [sign_key]

  let result =
    jwt.verify_access_token_with_keys(
      config,
      token,
      keys,
      session.now_unix_seconds(),
    )

  case result {
    Error(types.JwtError(_)) -> Nil
    _ -> panic as "Expected JWT issuer validation error"
  }
}

pub fn jwt_authentication_rejects_expired_token_test() {
  let assert Ok(config) = demo_config()
  let sign_key = test_signing_key()
  let token =
    signed_token(
      sign_key: sign_key,
      issuer: config.jwt_issuer,
      audience: config.jwt_audience,
      permissions: ["read:protected_resource"],
      exp: session.now_unix_seconds() - 10,
    )
  let keys = [sign_key]

  let result =
    jwt.verify_access_token_with_keys(
      config,
      token,
      keys,
      session.now_unix_seconds(),
    )

  case result {
    Error(types.JwtError(_)) | Error(types.AuthenticationError(_)) -> Nil
    _ -> panic as "Expected expired token rejection"
  }
}

pub fn require_permission_rejects_missing_permission_test() {
  let claims =
    types.JwtClaims(
      sub: "user_123",
      sid: "session_123",
      iss: "https://api.workos.com/",
      exp: session.now_unix_seconds() + 300,
      iat: option.None,
      jti: option.None,
      act_sub: option.None,
      org_id: option.Some("org_123"),
      role: option.Some("member"),
      roles: ["member"],
      permissions: ["read:reports"],
      entitlements: [],
    )

  let result = session.require_permission(claims, "read:protected_resource")

  case result {
    Error(types.AuthorizationError(_)) -> Nil
    _ -> panic as "Expected authorization error"
  }
}

pub fn require_permission_accepts_present_permission_test() {
  let claims =
    types.JwtClaims(
      sub: "user_123",
      sid: "session_123",
      iss: "https://api.workos.com/",
      exp: session.now_unix_seconds() + 300,
      iat: option.None,
      jti: option.None,
      act_sub: option.None,
      org_id: option.Some("org_123"),
      role: option.Some("member"),
      roles: ["member"],
      permissions: ["read:reports", "read:protected_resource"],
      entitlements: [],
    )

  let assert Ok(Nil) =
    session.require_permission(claims, "read:protected_resource")
}

pub fn require_organization_accepts_matching_org_test() {
  let claims =
    types.JwtClaims(
      sub: "user_123",
      sid: "session_123",
      iss: "https://api.workos.com/",
      exp: session.now_unix_seconds() + 300,
      iat: option.None,
      jti: option.None,
      act_sub: option.None,
      org_id: option.Some("org_123"),
      role: option.Some("member"),
      roles: ["member"],
      permissions: [],
      entitlements: [],
    )

  let assert Ok(Nil) = session.require_organization(claims, "org_123")
}

pub fn require_organization_rejects_mismatch_test() {
  let claims =
    types.JwtClaims(
      sub: "user_123",
      sid: "session_123",
      iss: "https://api.workos.com/",
      exp: session.now_unix_seconds() + 300,
      iat: option.None,
      jti: option.None,
      act_sub: option.None,
      org_id: option.Some("org_123"),
      role: option.Some("member"),
      roles: ["member"],
      permissions: [],
      entitlements: [],
    )

  let result = session.require_organization(claims, "org_999")

  case result {
    Error(types.AuthorizationError(_)) -> Nil
    _ -> panic as "Expected organization mismatch authorization error"
  }
}

pub fn jwks_url_trims_trailing_slash_test() {
  let assert Ok(config) =
    config.new(
      client_id: "client_123",
      api_key: "sk_test_123",
      redirect_uri: "http://localhost:8000/callback",
      cookie_secret: "super-secret",
    )
    |> result.map(config.with_jwks_base_url(_, "https://custom.example.com/"))

  let url = config.jwks_url(config)

  assert url == "https://custom.example.com/sso/jwks/client_123"
}

fn demo_config() -> Result(config.Config, config.ConfigError) {
  config.new(
    client_id: "client_123",
    api_key: "sk_test_123",
    redirect_uri: "http://localhost:8000/callback",
    cookie_secret: "super-secret",
  )
}

fn signed_token(
  sign_key sign_key: jwk.Jwk,
  issuer issuer: String,
  audience audience: String,
  permissions permissions: List(String),
  exp exp: Int,
) -> String {
  let claims =
    gose_jwt.claims()
    |> gose_jwt.with_subject("user_123")
    |> gose_jwt.with_issuer(issuer)
    |> gose_jwt.with_audience(audience)
    |> gose_jwt.with_expiration(timestamp.from_unix_seconds(exp))
    |> gose_jwt.with_issued_at(timestamp.system_time())

  let assert Ok(claims) =
    gose_jwt.with_claim(claims, "sid", json.string("session_123"))
  let assert Ok(claims) =
    gose_jwt.with_claim(claims, "org_id", json.string("org_123"))
  let assert Ok(claims) =
    gose_jwt.with_claim(claims, "role", json.string("member"))
  let assert Ok(claims) =
    gose_jwt.with_claim(claims, "roles", json.array(["member"], json.string))
  let assert Ok(claims) =
    gose_jwt.with_claim(
      claims,
      "permissions",
      json.array(permissions, json.string),
    )
  let assert Ok(claims) =
    gose_jwt.with_claim(
      claims,
      "entitlements",
      json.array(["audit-logs"], json.string),
    )
  let assert Ok(claims) =
    gose_jwt.with_claim(
      claims,
      "act",
      json.object([#("sub", json.string("admin@foocorp.com"))]),
    )

  let assert Ok(signed) =
    gose_jwt.sign(jwa.JwsRsaPkcs1(jwa.RsaPkcs1Sha256), claims, sign_key)

  gose_jwt.serialize(signed)
}

fn test_signing_key() -> jwk.Jwk {
  let assert Ok(key) = jwk.generate_rsa(2048)
  key
}
