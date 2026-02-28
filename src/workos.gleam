import dot_env/env
import gleam/http/request
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import wisp
import workos/config
import workos/jwt
import workos/organization_membership
import workos/session
import workos/types.{
  AuthenticationError,
  ConfigError,
  type JwtClaims,
  type OrganizationMembership,
  type WorkosError,
}

const oauth_state_cookie = "__workos_oauth_state"
const oauth_state_ttl_seconds = 600

/// Starts the WorkOS OAuth flow by redirecting the user to WorkOS.
///
/// This function also stores a signed, short-lived `state` cookie used to
/// prevent CSRF in the callback handler.
///
/// ## Example
///
/// ```gleam
/// pub fn login(req: wisp.Request) {
///   case workos.login_redirect(req) {
///     Ok(response) -> response
///     Error(_) -> wisp.redirect(to: "/login-error")
///   }
/// }
/// ```
pub fn login_redirect(req: wisp.Request) -> Result(wisp.Response, WorkosError) {
  use cfg <- result.try(load_config())
  let state = wisp.random_string(24)
  Ok(
    wisp.redirect(to: session.authorization_url(cfg, state))
    |> wisp.set_cookie(
      req,
      oauth_state_cookie,
      state,
      wisp.Signed,
      oauth_state_ttl_seconds,
    ),
  )
}

/// Handles the OAuth callback from WorkOS and creates the session cookie.
///
/// The callback validates the OAuth `state`, exchanges the authorization code
/// for a session, then redirects to `redirect_to`.
///
/// ## Example
///
/// ```gleam
/// pub fn callback(req: wisp.Request) {
///   case workos.callback_response(req, "/dashboard") {
///     Ok(response) -> response
///     Error(_) -> wisp.redirect(to: "/login")
///   }
/// }
/// ```
pub fn callback_response(
  req: wisp.Request,
  redirect_to: String,
) -> Result(wisp.Response, WorkosError) {
  use cfg <- result.try(load_config())
  use returned_state <- result.try(
    list.key_find(wisp.get_query(req), "state")
    |> result.map_error(fn(_) {
      AuthenticationError("Missing state parameter in callback")
    }),
  )
  use expected_state <- result.try(
    wisp.get_cookie(req, oauth_state_cookie, wisp.Signed)
    |> result.map_error(fn(_) {
      AuthenticationError("Missing or invalid OAuth state cookie")
    }),
  )
  use _ <- result.try(case returned_state == expected_state {
    True -> Ok(Nil)
    False -> Error(AuthenticationError("OAuth state mismatch"))
  })
  use code <- result.try(
    list.key_find(wisp.get_query(req), "code")
    |> result.map_error(fn(_) {
      AuthenticationError("Missing authorization code in callback")
    }),
  )
  use session_data <- result.try(
    session.exchange_code_for_session(
      cfg,
      code,
      option.None,
      session.now_unix_seconds(),
    ),
  )
  Ok(
    wisp.redirect(to: redirect_to)
    |> session.set_session_cookie(cfg, session_data)
    |> wisp.set_cookie(req, oauth_state_cookie, "", wisp.Signed, 0),
  )
}

/// Returns validated JWT claims for the authenticated user.
///
/// The function reads the session cookie and verifies the access token.
///
/// ## Example
///
/// ```gleam
/// pub fn user_id_or_guest(req: wisp.Request) {
///   case workos.authenticated_claims(req) {
///     Ok(claims) -> claims.sub
///     Error(_) -> "guest"
///   }
/// }
/// ```
pub fn authenticated_claims(req: wisp.Request) -> Result(JwtClaims, WorkosError) {
  use cfg <- result.try(load_config())
  let cookies = request.get_cookies(req)
  use session_data <- result.try(
    session.session_from_cookies(cfg, cookies, session.now_unix_seconds()),
  )
  jwt.verify_access_token(cfg, session_data.access_token, session.now_unix_seconds())
}

/// Returns both authenticated claims and all organization memberships.
///
/// Use this when a route needs identity plus org membership context together.
///
/// ## Example
///
/// ```gleam
/// pub fn load_account_context(req: wisp.Request) {
///   case workos.authenticated_context(req) {
///     Ok(#(claims, memberships)) -> Ok(#(claims.sub, memberships))
///     Error(err) -> Error(err)
///   }
/// }
/// ```
pub fn authenticated_context(
  req: wisp.Request,
) -> Result(#(JwtClaims, List(OrganizationMembership)), WorkosError) {
  use cfg <- result.try(load_config())
  let cookies = request.get_cookies(req)
  use session_data <- result.try(
    session.session_from_cookies(cfg, cookies, session.now_unix_seconds()),
  )
  use claims <- result.try(
    jwt.verify_access_token(cfg, session_data.access_token, session.now_unix_seconds()),
  )
  use memberships <- result.try(
    organization_membership.list_for_user(cfg, claims.sub),
  )
  Ok(#(claims, memberships))
}

/// Fetches a membership by ID and ensures it belongs to the authenticated user.
///
/// Returns an authentication error if the membership is owned by another user.
///
/// ## Example
///
/// ```gleam
/// pub fn load_membership(req: wisp.Request, id: String) {
///   case workos.membership_by_id(req, id) {
///     Ok(membership) -> Ok(membership)
///     Error(err) -> Error(err)
///   }
/// }
/// ```
pub fn membership_by_id(
  req: wisp.Request,
  membership_id: String,
) -> Result(OrganizationMembership, WorkosError) {
  use cfg <- result.try(load_config())
  use claims <- result.try(authenticated_claims(req))
  use membership <- result.try(
    organization_membership.get_by_id(cfg, membership_id),
  )
  use _ <- result.try(case membership.user_id == claims.sub {
    True -> Ok(Nil)
    False ->
      Error(
        AuthenticationError(
          "Organization membership does not belong to authenticated user",
        ),
      )
  })
  Ok(membership)
}

/// Updates a membership role after confirming user ownership of the membership.
///
/// This protects against changing roles on memberships for another user.
///
/// ## Example
///
/// ```gleam
/// pub fn change_role(req: wisp.Request, id: String) {
///   case workos.update_membership_role(req, id, "admin") {
///     Ok(updated_membership) -> Ok(updated_membership)
///     Error(err) -> Error(err)
///   }
/// }
/// ```
pub fn update_membership_role(
  req: wisp.Request,
  membership_id: String,
  role_slug: String,
) -> Result(OrganizationMembership, WorkosError) {
  use cfg <- result.try(load_config())
  use claims <- result.try(authenticated_claims(req))
  use membership <- result.try(
    organization_membership.get_by_id(cfg, membership_id),
  )
  use _ <- result.try(case membership.user_id == claims.sub {
    True -> Ok(Nil)
    False ->
      Error(
        AuthenticationError(
          "Organization membership does not belong to authenticated user",
        ),
      )
  })
  organization_membership.update_role(cfg, membership_id, role_slug)
}

/// Clears the WorkOS session cookie and redirects the user.
///
/// ## Example
///
/// ```gleam
/// pub fn logout(_req: wisp.Request) {
///   case workos.logout_redirect(to: "/") {
///     Ok(response) -> response
///     Error(_) -> wisp.redirect(to: "/logout-error")
///   }
/// }
/// ```
pub fn logout_redirect(to url: String) -> Result(wisp.Response, WorkosError) {
  use cfg <- result.try(load_config())
  Ok(wisp.redirect(to: url) |> session.clear_session_cookie(cfg))
}

fn load_config() -> Result(config.Config, WorkosError) {
  use client_id <- result.try(required_env("WORKOS_CLIENT_ID"))
  use api_key <- result.try(required_env("WORKOS_API_KEY"))
  use redirect_uri <- result.try(required_env("WORKOS_REDIRECT_URI"))
  use cookie_secret <- result.try(required_env("WORKOS_COOKIE_SECRET"))

  config.new(client_id:, api_key:, redirect_uri:, cookie_secret:)
  |> result.map(config.with_cookie_secure(_, False))
  |> result.map_error(fn(err) { ConfigError(string.inspect(err)) })
}

fn required_env(name: String) -> Result(String, WorkosError) {
  env.get_string(name)
  |> result.map_error(fn(_) {
    ConfigError("Missing environment variable: " <> name)
  })
}
