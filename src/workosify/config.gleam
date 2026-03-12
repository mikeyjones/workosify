import gleam/http/cookie
import gleam/option.{type Option}
import gleam/result
import gleam/string

pub type Config {
  Config(
    client_id: String,
    api_key: String,
    redirect_uri: String,
    api_base_url: String,
    authorize_path: String,
    authenticate_path: String,
    jwks_base_url: String,
    cookie_name: String,
    cookie_secret: String,
    cookie_secure: Bool,
    cookie_same_site: cookie.SameSitePolicy,
    cookie_domain: Option(String),
    cookie_path: String,
    cookie_max_age_seconds: Int,
    scope: Option(String),
    jwt_issuer: String,
    jwt_audience: String,
  )
}

pub type ConfigError {
  MissingRequiredField(field: String)
  InvalidField(field: String, reason: String)
}

pub fn new(
  client_id client_id: String,
  api_key api_key: String,
  redirect_uri redirect_uri: String,
  cookie_secret cookie_secret: String,
) -> Result(Config, ConfigError) {
  Config(
    client_id: client_id,
    api_key: api_key,
    redirect_uri: redirect_uri,
    api_base_url: "https://api.workos.com",
    authorize_path: "/user_management/authorize",
    authenticate_path: "/user_management/authenticate",
    jwks_base_url: "https://api.workos.com",
    cookie_name: "__workos_session",
    cookie_secret: cookie_secret,
    cookie_secure: True,
    cookie_same_site: cookie.Lax,
    cookie_domain: option.None,
    cookie_path: "/",
    cookie_max_age_seconds: 60 * 60 * 24,
    scope: option.None,
    jwt_issuer: "https://api.workos.com/",
    jwt_audience: client_id,
  )
  |> validate
}

pub fn with_cookie_name(config: Config, name: String) -> Config {
  Config(..config, cookie_name: name)
}

pub fn with_cookie_secure(config: Config, secure: Bool) -> Config {
  Config(..config, cookie_secure: secure)
}

pub fn with_cookie_max_age_seconds(config: Config, seconds: Int) -> Config {
  Config(..config, cookie_max_age_seconds: seconds)
}

pub fn with_cookie_domain(config: Config, domain: Option(String)) -> Config {
  Config(..config, cookie_domain: domain)
}

pub fn with_scope(config: Config, scope: Option(String)) -> Config {
  Config(..config, scope:)
}

pub fn with_jwks_base_url(config: Config, base_url: String) -> Config {
  Config(..config, jwks_base_url: base_url)
}

pub fn with_jwt_issuer(config: Config, issuer: String) -> Config {
  Config(..config, jwt_issuer: issuer)
}

pub fn with_jwt_audience(config: Config, audience: String) -> Config {
  Config(..config, jwt_audience: audience)
}

pub fn jwks_url(config: Config) -> String {
  let base_url = case string.ends_with(config.jwks_base_url, "/") {
    True -> string.drop_end(config.jwks_base_url, 1)
    False -> config.jwks_base_url
  }

  base_url <> "/sso/jwks/" <> config.client_id
}

pub fn validate(config: Config) -> Result(Config, ConfigError) {
  use _ <- result.try(non_empty("client_id", config.client_id))
  use _ <- result.try(non_empty("api_key", config.api_key))
  use _ <- result.try(non_empty("redirect_uri", config.redirect_uri))
  use _ <- result.try(non_empty("cookie_name", config.cookie_name))
  use _ <- result.try(non_empty("cookie_secret", config.cookie_secret))
  use _ <- result.try(non_empty("api_base_url", config.api_base_url))
  use _ <- result.try(non_empty("authorize_path", config.authorize_path))
  use _ <- result.try(non_empty("authenticate_path", config.authenticate_path))
  use _ <- result.try(non_empty("jwks_base_url", config.jwks_base_url))
  use _ <- result.try(non_empty("cookie_path", config.cookie_path))
  use _ <- result.try(non_empty("jwt_issuer", config.jwt_issuer))
  use _ <- result.try(non_empty("jwt_audience", config.jwt_audience))
  use _ <- result.try(positive(
    "cookie_max_age_seconds",
    config.cookie_max_age_seconds,
  ))
  Ok(config)
}

fn non_empty(field: String, value: String) -> Result(Nil, ConfigError) {
  case string.trim(value) == "" {
    True -> Error(MissingRequiredField(field))
    False -> Ok(Nil)
  }
}

fn positive(field: String, value: Int) -> Result(Nil, ConfigError) {
  case value > 0 {
    True -> Ok(Nil)
    False -> Error(InvalidField(field, "must be greater than zero"))
  }
}
