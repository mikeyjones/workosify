import gleam/option
import gleam/result
import gleam/string
import workos/api_key
import workos/config
import workos/feature_flag
import workos/organization
import workos/user
import workos/types.{
  ConfigError,
  type ApiKey,
  type ApiKeyList,
  type CreateApiKeyForOrganization,
  type CreateOrganization,
  type FeatureFlag,
  type FeatureFlagList,
  type ManagedOrganization,
  type ManagedOrganizationList,
  type CreateUser,
  type ListUsers,
  type ManagedUser,
  type ManagedUserList,
  type UpdateOrganization,
  type UpdateUser,
  type WorkosError,
}

pub type UserManagement {
  UserManagement(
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

const placeholder_client_id = "client_placeholder"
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
  use cfg <- result.try(build_config(api_key))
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

fn build_config(api_key: String) -> Result(config.Config, WorkosError) {
  config.new(
    client_id: placeholder_client_id,
    api_key: api_key,
    redirect_uri: placeholder_redirect_uri,
    cookie_secret: placeholder_cookie_secret,
  )
  |> result.map(config.with_cookie_secure(_, False))
  |> result.map_error(fn(err) { ConfigError(string.inspect(err)) })
}
