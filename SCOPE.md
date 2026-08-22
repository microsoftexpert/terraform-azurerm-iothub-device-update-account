# SCOPE — `terraform-azurerm-iothub-device-update-account`

## Design intent

Creates a Device Update for IoT Hub account: the management surface that hosts update instances. Eight inputs,
and two of them carry decisions worth stating explicitly.

`public_network_access_enabled` **defaults to `false` here, diverging from the provider's `true`** — and unlike
most secure defaults in this suite, that one has a prerequisite: with public access off, the account is
reachable only through a private endpoint this module does not create. `sku` was examined and **left at the
provider's `Standard`**, because the cheaper value is not the safer one and the field is force-new, so
outgrowing `Free` means a rebuild.

## In scope

| Resource / block | Cardinality |
|---|---|
| `azurerm_iothub_device_update_account.this` | single — one per name, per resource group |
| `identity` | 0–1, system- and/or user-assigned |
| `timeouts` | 0–1, all four operations |

**This module owns exactly one resource type.** It does not create the resource group, any user-assigned
identity, the private endpoint its own default implies, or any instance beneath it.

## Out of scope / consumed by id

| Not created here | Owned by |
|---|---|
| The resource group | `terraform-azurerm-resource-group` |
| **User-assigned identities** | `terraform-azurerm-user-assigned-identity` — referenced by **Resource ID** |
| 🔴 **The private endpoint this module's default requires** | `terraform-azurerm-private-endpoint`. Not created here, and without it a default-configured account is unreachable |
| **Update instances** | `terraform-azurerm-iothub-device-update-instance`, which consumes this module's `id` |
| **Role assignments for the account's identity** | `terraform-azurerm-role-assignments` — most usefully `Storage Blob Data Contributor` for instance diagnostics |
| 🔴 **Update content, device groups and deployments** | **Nobody.** These are data-plane operations the provider does not expose at all |

## Consumes

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | name | `terraform-azurerm-resource-group` → **`name`** |
| `location` | region | `terraform-azurerm-resource-group` → **`location`** |
| `identity.identity_ids` | **Resource IDs** | `terraform-azurerm-user-assigned-identity` → **`id`** |

**Nothing secret is consumed.** The sibling instance module is the opposite — it takes a storage account
connection string.

## 🔑 Required Azure RBAC Roles / Permissions

| Principal | Permission | Scope | Why |
|---|---|---|---|
| The Terraform identity | **`Contributor`**, or a custom role with `Microsoft.DeviceUpdate/accounts/write` | The resource group | Creating and updating the account |
| The Terraform identity | `Microsoft.DeviceUpdate/accounts/read` | The account | Refresh, plan, and the existence check |
| The Terraform identity | `Microsoft.DeviceUpdate/accounts/delete` | The account | Destroy — **and every SKU change**, which is a replacement |
| The Terraform identity | **`Microsoft.ManagedIdentity/userAssignedIdentities/assign/action`** | Each user-assigned identity | Only when `identity.type` includes `UserAssigned` |
| **The account's own identity** | **`Storage Blob Data Contributor`** | The diagnostic storage account | Only when the sibling instance enables diagnostics. Granted by a separate module |

✅ **Plan access is NOT credential access.** Every input is a name, a region, an enum, a boolean or a Resource
ID, and the computed attributes are the account ID, its hostname and its identity IDs — none of them secret.

⚠️ **`host_name` is emitted unredacted, deliberately.** It is an endpoint address, and reaching it still
requires an Entra ID token. Redacting it would hide a value from plan review while protecting nothing — the same
reasoning this suite applies to public keys and thumbprints.

⚠️ **The identity this module creates is a grantee, not a grant.** Configuring `identity` gives the account a
principal; it confers nothing until a role assignment references it.

## Azure Prerequisites

- **`Microsoft.DeviceUpdate` registered** on the subscription.
- **A region where Device Update is available.** Not every region offers it, and the set changes — which is why
  `location` is not restricted to a closed list here.
- 🔴 **A private endpoint, if this module's default `public_network_access_enabled = false` is accepted.**
  Without one the account is unreachable by the Device Update service and its clients.
- ⚠️ **Any user-assigned identities already created**, when `identity.type` includes `UserAssigned`.
- 🔴 **A decision about the SKU before the first apply**, because changing it later replaces the account and
  every instance beneath it.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Account Resource ID | **`terraform-azurerm-iothub-device-update-instance`** |
| `name` / `resource_group_name` / `location` | Force-new identity; `location` normalised | Review |
| `host_name` | Data-plane hostname | A Device Update client. **Not sensitive** |
| `sku` / `account_is_on_the_free_tier` | Billing tier | **`check` blocks** |
| `public_network_access_enabled` | As configured | Review |
| `diverges_from_the_provider_default_on_public_network_access` | Derived | **Design review** |
| `reachable_only_through_a_private_endpoint` | Derived | **Prerequisite check** |
| `identity_principal_id` / `identity_tenant_id` | System-assigned identity, or null | `terraform-azurerm-role-assignments` |
| `has_identity` / `uses_system_assigned_identity` / `uses_user_assigned_identity` / `identity_ids` | Derived | Review |
| `the_identity_ids_rule_is_enforced_in_the_expand_path_not_the_schema` | Constant `true` | Design review |
| `changing_the_sku_replaces_the_account_and_its_instances` | Constant `true` | **Change review** |
| `creating_this_deploys_no_update_content` | Constant `true` | **Read this** |
| `only_the_tags_and_network_and_identity_settings_update_in_place` | Constant `true` | Change planning |
| `accepts_no_credential` | Constant `true` | Security review |

**No output is sensitive**, because nothing on this resource is a secret.

## Provider gotchas

- 🔴 **`sku` is FORCE-NEW**, with a closed case-sensitive set of `Free` and `Standard` and a default of
  `Standard`. Changing it destroys the account, and an instance cannot outlive its account. *(Provider Go
  source; provider documentation, per argument.)*
- 🔴 **`public_network_access_enabled` defaults to `true`** in the provider. *(Provider Go source,
  `Default: true`; provider documentation.)*
- 🔴 **`identity_ids` is required when `type` includes `UserAssigned`, and the rule is NOT in the schema.** The
  provider declares no `ConflictsWith`, `RequiredWith` or `CustomizeDiff` — the requirement is a `~>` note in
  the documentation, raised while expanding the identity block at apply time. *(Provider documentation, `~>`
  note; provider Go source, `identity.ExpandLegacySystemAndUserAssignedMap`.)*
- ⚠️ **The combined identity value is `"SystemAssigned, UserAssigned"`** — comma, single space. *(Provider
  documentation; the provider's common identity schema.)*
- ⚠️ **`name` is 3–24 characters, alphanumerics and single hyphens, beginning with an alphanumeric, no
  consecutive hyphens — and the validator is properly ANCHORED.** Worth stating because the shared-access-policy
  validator elsewhere in this family is not. *(Provider Go source,
  `validate.IotHubDeviceUpdateAccountName`.)*
- ⚠️ **`location` and `resource_group_name` are force-new via `commonschema` helpers**, which set `ForceNew`
  internally and therefore hide it from a grep of this file. *(Provider Go source.)*
- ⚠️ **`host_name` is the only computed attribute besides the ID**, and it is not marked sensitive. *(Binary
  schema.)*
- ⚠️ **The existence check is `metadata.ResourceRequiresImport`**, gated on the provider's skip-import-check
  feature. *(Provider Go source.)*
- ⚠️ **No CMK, no diagnostic-settings surface, no private-endpoint sub-resource** on this resource. *(Binary
  schema.)*

## Design decisions

- **One flip made: `public_network_access_enabled` to `false`.** This suite's standing rule is that the empty
  call produces the closed resource and the caller types the extra characters to open it. What makes this flip
  unusual is that it does not merely narrow access — it makes the account unreachable until a private endpoint
  exists. That is why the divergence and its consequence are **two separate outputs**: a reader must not confuse
  "this is closed" with "this works". The opt-out is one line and the module says so.
- **One flip declined: `sku` stays `Standard`.** `Free` is the cheaper value, not the safer one; its platform
  limits are invisible from here; and because the field is force-new, a deployment that outgrows the free tier
  faces a rebuild rather than a resize. Defaulting to it would make a cost decision silently and charge for it
  later. This suite treats a default examined and left alone as a finding worth recording.
- **`identity` defaults to null rather than to a system-assigned identity.** Creating a principal nobody asked
  for is not harmless: it appears in directory queries and access reviews, and it invites a role assignment that
  was never designed. An identity is needed only for diagnostics or content access, so the caller opts in.
- **The identity pairing is enforced at parse time even though the provider enforces it at apply time.** Both
  directions are checked: `identity_ids` required with a `UserAssigned` type, and rejected with a plain
  `SystemAssigned` type, because Azure creates that identity and there is no ID to supply.
- **The `optional()` attribute is read with the function INSIDE the `try`.** `identity_ids` is an unset
  `optional()` attribute when omitted, and reading it then yields `null` rather than raising — so
  `try(var.identity.identity_ids, [])` returns that null straight through and `length(null)` fails as a
  *condition-evaluation* error rather than a validation failure. Every check here uses
  `try(length(...), 0)` instead, and the fixture harness confirmed the difference before it shipped.
- **`location` is normalised but not restricted.** Lower-casing and stripping spaces makes `"East US"` and
  `"eastus"` compare equal; a closed region list is declined because Device Update is unavailable in some
  regions and the set moves, so any fixed list would reject legal input the moment Azure adds one.
- **The two force-new fields are separated by cost, not lumped together.** Renaming rebuilds one record;
  changing the SKU rebuilds the account *and* every instance under it — and if those instances live in another
  configuration, this account's plan will not mention them at all.
- **What the module cannot do is stated positively.** `creating_this_deploys_no_update_content` exists because
  the natural expectation of a "device update" resource is that it updates devices. It does not: content import,
  device groups and deployments are data-plane operations with no provider surface.
