import gleam/http/response
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/time/timestamp
import gleam/uri
import workos/config.{Config, type Config}
import workos/cookie
import workos/http as workos_http
import workos/jwt
import workos/types.{
  AuthCodeExchange,
  AuthenticationError,
  AuthorizationError,
  GetLogoutUrl,
  LoadSealedSession,
  SealedSessionRefreshResult,
  SessionData,
  type JwtClaims,
  type GetLogoutUrlFromSealedSession,
  type GetLogoutUrl,
  type GetLogoutUrlFromSessionCookie,
  type LoadSealedSession,
  type RefreshSealedSession,
  type SealedSessionRefreshResult,
  type SessionData,
  type WorkosError,
  SessionError,
}

pub fn authorization_url(
  config: Config,
  state: String,
) -> String {
  let scope_query = case config.scope {
    option.Some(scope) -> [#("scope", scope)]
    option.None -> []
  }

  let query =
    [
      #("client_id", config.client_id),
      #("redirect_uri", config.redirect_uri),
      #("response_type", "code"),
      #("provider", "authkit"),
      #("state", state),
    ]
    |> list.append(scope_query)
    |> list.map(fn(param) {
      uri.percent_encode(param.0) <> "=" <> uri.percent_encode(param.1)
    })
    |> string.join(with: "&")

  config.api_base_url <> config.authorize_path <> "?" <> query
}

pub fn exchange_code_for_session(
  config: Config,
  code: String,
  code_verifier: option.Option(String),
  now_unix_seconds: Int,
) -> Result(SessionData, WorkosError) {
  let exchange = AuthCodeExchange(code:, code_verifier:)

  use token_response <- result.try(workos_http.exchange_code(config, exchange))

  let expires_at = case token_response.expires_in {
    option.Some(seconds) -> now_unix_seconds + seconds
    option.None -> now_unix_seconds + config.cookie_max_age_seconds
  }

  Ok(
    SessionData(
      access_token: token_response.access_token,
      refresh_token: token_response.refresh_token,
      expires_at: expires_at,
      user: token_response.user,
      organization: token_response.organization,
    ),
  )
}

pub fn exchange_refresh_token_for_session(
  config: Config,
  refresh_token: String,
  now_unix_seconds: Int,
) -> Result(SessionData, WorkosError) {
  use token_response <- result.try(
    workos_http.exchange_refresh_token(config, refresh_token),
  )

  let expires_at = case token_response.expires_in {
    option.Some(seconds) -> now_unix_seconds + seconds
    option.None -> now_unix_seconds + config.cookie_max_age_seconds
  }

  Ok(
    SessionData(
      access_token: token_response.access_token,
      refresh_token: token_response.refresh_token,
      expires_at: expires_at,
      user: token_response.user,
      organization: token_response.organization,
    ),
  )
}

pub fn get_logout_url(config: Config, input: GetLogoutUrl) -> String {
  let base_query = [#("session_id", input.session_id)]
  let query = case input.return_to {
    option.Some(return_to) -> [#("return_to", return_to), ..base_query]
    option.None -> base_query
  }

  let encoded_query =
    query
    |> list.map(fn(param) {
      uri.percent_encode(param.0) <> "=" <> uri.percent_encode(param.1)
    })
    |> string.join(with: "&")

  config.api_base_url <> "/user_management/sessions/logout?" <> encoded_query
}

pub fn get_logout_url_from_session_cookie(
  config: Config,
  input: GetLogoutUrlFromSessionCookie,
) -> Result(String, WorkosError) {
  use session <- result.try(
    cookie.decode_session_cookie_value(
      config,
      input.session_cookie,
      input.now_unix_seconds,
    ),
  )
  use claims <- result.try(
    jwt.verify_access_token(config, session.access_token, input.now_unix_seconds),
  )

  Ok(
    get_logout_url(
      config,
      GetLogoutUrl(session_id: claims.sid, return_to: input.return_to),
    ),
  )
}

pub fn load_sealed_session(
  config: Config,
  input: LoadSealedSession,
) -> Result(SessionData, WorkosError) {
  let session_config = with_cookie_password(config, input.cookie_password)
  cookie.decode_session_cookie_value(
    session_config,
    input.session_data,
    input.now_unix_seconds,
  )
}

pub fn authenticate_sealed_session(
  config: Config,
  input: LoadSealedSession,
) -> Result(JwtClaims, WorkosError) {
  use session <- result.try(load_sealed_session(config, input))
  let verify_config = with_cookie_password(config, input.cookie_password)
  jwt.verify_access_token(verify_config, session.access_token, input.now_unix_seconds)
}

pub fn refresh_sealed_session(
  config: Config,
  input: RefreshSealedSession,
) -> Result(SealedSessionRefreshResult, WorkosError) {
  let session_config = with_cookie_password(config, input.cookie_password)
  use current_session <- result.try(
    cookie.decode_session_cookie_value(
      session_config,
      input.session_data,
      input.now_unix_seconds,
    ),
  )
  use refresh_token <- result.try(case current_session.refresh_token {
    option.Some(token) -> Ok(token)
    option.None ->
      Error(SessionError("Session does not contain a refresh token"))
  })
  use refreshed <- result.try(
    exchange_refresh_token_for_session(
      session_config,
      refresh_token,
      input.now_unix_seconds,
    ),
  )
  let sealed_session = cookie.encode_session_cookie_value(session_config, refreshed)
  Ok(SealedSessionRefreshResult(session: refreshed, sealed_session: sealed_session))
}

pub fn get_logout_url_from_sealed_session(
  config: Config,
  input: GetLogoutUrlFromSealedSession,
) -> Result(String, WorkosError) {
  let load_input =
    LoadSealedSession(
      client_id: input.client_id,
      session_data: input.session_data,
      cookie_password: input.cookie_password,
      now_unix_seconds: input.now_unix_seconds,
    )
  use claims <- result.try(authenticate_sealed_session(config, load_input))
  Ok(
    get_logout_url(
      config,
      GetLogoutUrl(session_id: claims.sid, return_to: input.return_to),
    ),
  )
}

pub fn session_from_cookies(
  config: Config,
  cookies: List(#(String, String)),
  now_unix_seconds: Int,
) -> Result(SessionData, WorkosError) {
  use signed_cookie <- result.try(cookie.read_cookie(cookies, config.cookie_name))
  cookie.decode_session_cookie_value(config, signed_cookie, now_unix_seconds)
}

fn with_cookie_password(config: Config, cookie_password: String) -> Config {
  Config(..config, cookie_secret: cookie_password)
}

pub fn set_session_cookie(
  response: response.Response(body),
  config: Config,
  session: SessionData,
) -> response.Response(body) {
  cookie.put_session_cookie(response, config, session)
}

pub fn clear_session_cookie(
  response: response.Response(body),
  config: Config,
) -> response.Response(body) {
  cookie.clear_session_cookie(response, config)
}

pub fn now_unix_seconds() -> Int {
  timestamp.system_time()
  |> timestamp.to_unix_seconds_and_nanoseconds
  |> fn(pair) { pair.0 }
}

pub fn authenticate_request(
  config: Config,
  headers: List(#(String, String)),
  now_unix_seconds: Int,
) -> Result(JwtClaims, WorkosError) {
  use token <- result.try(jwt.extract_bearer_token(headers))
  jwt.verify_access_token(config, token, now_unix_seconds)
}

pub fn require_permission(
  claims: JwtClaims,
  permission: String,
) -> Result(Nil, WorkosError) {
  case list.contains(claims.permissions, permission) {
    True -> Ok(Nil)
    False -> Error(AuthorizationError("Missing required permission: " <> permission))
  }
}

pub fn require_organization(
  claims: JwtClaims,
  organization_id: String,
) -> Result(Nil, WorkosError) {
  case claims.org_id {
    option.Some(org_id) if org_id == organization_id -> Ok(Nil)
    option.Some(_) -> Error(AuthorizationError("Organization mismatch"))
    option.None ->
      Error(AuthenticationError("JWT did not include an organization claim"))
  }
}
