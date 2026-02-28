# wisp_workos

[![Package Version](https://img.shields.io/hexpm/v/wisp_workos)](https://hex.pm/packages/wisp_workos)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/wisp_workos/)

```sh
gleam add wisp_workos@1
```

```gleam
import gleam/option
import workos
import workos/types

pub fn main() -> Nil {
  let assert Ok(client) = workos.new("sk_test_123")

  // Example: user management API
  let create_user_input =
    types.CreateUser(
      email: "marcelina@example.com",
      password: option.Some("s3cret"),
      password_hash: option.None,
      password_hash_type: option.None,
      first_name: option.Some("Marcelina"),
      last_name: option.Some("Davis"),
      email_verified: option.Some(False),
      external_id: option.None,
    )
  let _create_result =
    client.user_management.create_user(create_user_input)

  // Example: feature flags API
  let _flags =
    client.feature_management.list_feature_flags()

  // Example: organizations API
  let _orgs =
    client.org_management.list_organizations(option.None)
}
```

Further documentation can be found at <https://hexdocs.pm/wisp_workos>.

## Development

```sh
gleam run   # Run the project
gleam test  # Run the tests
```
