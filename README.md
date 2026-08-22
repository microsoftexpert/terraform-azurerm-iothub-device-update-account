# ☁️ Azure **IoT Hub Device Update Account** Terraform Module

> Creates a Device Update for IoT Hub account — the management surface that hosts update instances. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC)](#)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4)](#)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%208%20inputs-2E7D32)](#)
[![Posture](https://img.shields.io/badge/plan--only-004578)](#)

---

## 🧩 Overview

- 🏗️ Creates the Device Update **account**, the parent of every update instance.
- 🔒 Defaults `public_network_access_enabled` to **`false`** — a deliberate divergence from the provider.
- 🪪 Configures a system- and/or user-assigned managed identity, enforcing the `identity_ids` rule at parse time.
- 🧾 Reports the two changes that cost the most: the force-new SKU, and what a closed network actually requires.

> 💡 **Why it matters:** this is one of the few modules in the suite where the secure default **requires the surrounding network design to already exist**. Disabling public access is right, and it makes the account unreachable until a private endpoint is in place — so the divergence and its consequence each get their own output rather than being buried.

---

## ❤️ Support this project

If this module saves you time, a little support goes a long way:

- ⭐ **Star** the repository on GitHub.
- 🔗 **Connect** on LinkedIn: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee**: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

This diagram is shared with [`terraform-azurerm-iothub-device-update-instance`](../terraform-azurerm-iothub-device-update-instance), authored alongside it. **This module is the `...-iothub-device-update-account` node.**

```mermaid
flowchart TB
  RG["terraform-azurerm-resource-group"]
  UAI["terraform-azurerm-user-assigned-identity"]
  ACCT["terraform-azurerm-iothub-device-update-account"]
  INST["terraform-azurerm-iothub-device-update-instance"]
  HUB["terraform-azurerm-iothub"]
  SA["terraform-azurerm-storage-account"]
  RA["terraform-azurerm-role-assignments"]
  PE["terraform-azurerm-private-endpoint"]

  RG -->|"name and location"| ACCT
  UAI -->|"id feeds identity.identity_ids"| ACCT
  ACCT -->|"id feeds device_update_account_id"| INST
  HUB -->|"id feeds iothub_id, an ID not a name"| INST
  SA -->|"id and connection string, the secret half"| INST
  ACCT -->|"identity_principal_id"| RA
  RA -->|"Storage Blob Data Contributor on the account"| SA
  PE -.->|"required when public access is disabled"| ACCT
  ACCT -.->|"an instance cannot outlive its account"| INST

  classDef batch fill:#0078D4,stroke:#004578,color:#ffffff
  classDef anchor fill:#004578,stroke:#002d4d,color:#ffffff
  classDef ext fill:#f0f3f7,stroke:#9aa7b5,color:#1b2733
  class ACCT,INST batch
  class HUB anchor
  class RG,UAI,SA,RA,PE ext
```

---

## 🧬 What this module builds

```mermaid
flowchart TB
  NAME["name<br/>force new, 3 to 24 chars, no consecutive hyphens"]
  PARENT["resource_group_name<br/>location<br/>both force new, location normalised"]
  SKU["sku<br/>Free or Standard, FORCE NEW, default Standard"]
  NET["public_network_access_enabled<br/>defaults FALSE here, the provider says true"]
  IDENT["identity<br/>type plus identity_ids<br/>the pairing is enforced at parse time"]
  T["azurerm_iothub_device_update_account.this"]
  OUT["id<br/>host_name, not a secret<br/>identity_principal_id"]
  DIVERGE["diverges_from_the_provider_default_on_public_network_access<br/>reachable_only_through_a_private_endpoint"]
  COST["changing_the_sku_replaces_the_account_and_its_instances<br/>account_is_on_the_free_tier"]
  GAP["creating_this_deploys_no_update_content<br/>the_identity_ids_rule_is_enforced_in_the_expand_path_not_the_schema"]

  NAME --> T
  PARENT --> T
  SKU --> T
  NET --> T
  IDENT --> T
  T --> OUT
  NET --> DIVERGE
  SKU --> COST
  T --> GAP

  classDef keystone fill:#004578,stroke:#002d4d,color:#ffffff
  classDef io fill:#0078D4,stroke:#004578,color:#ffffff
  classDef note fill:#f0f3f7,stroke:#9aa7b5,color:#1b2733
  class T keystone
  class NAME,PARENT,SKU,NET,IDENT,OUT io
  class DIVERGE,COST,GAP note
```

| Resource | Cardinality | Notes |
|---|---|---|
| `azurerm_iothub_device_update_account.this` | one per name, per resource group | The parent of every instance; a SKU change replaces both |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None in this module** — the caller configures the provider, including the mandatory `features {}` block. |

**Schema notes that bite** — each verified against the live provider schema and source:

- 🔴 **`sku` is FORCE-NEW.** Moving between `Free` and `Standard` destroys the account **and every instance beneath it**.
- 🔴 **`public_network_access_enabled` defaults to `true` in the provider.** This module defaults it to `false` and says so.
- 🔴 **`identity_ids` is required when `type` includes `UserAssigned`** — documented in a `~>` note and raised **while expanding the identity block at apply time**. There is no `ConflictsWith`, `RequiredWith` or `CustomizeDiff`, so a schema-level grep finds nothing.
- ⚠️ **The combined identity value is spelled `"SystemAssigned, UserAssigned"`** — comma, single space. Other spacing is rejected.
- ⚠️ **`name` is 3–24 characters, alphanumerics and single hyphens, no consecutive hyphens** — and the provider's validator is **properly anchored** here, unlike the shared-access-policy validator elsewhere in this family.
- ⚠️ **`sku` is a closed, case-sensitive set** of `Free` and `Standard`.
- ⚠️ **`host_name` is computed** and is not a secret.
- ⚠️ **`location` and `resource_group_name` are force-new** via the provider's common schema helpers, which hide `ForceNew` from a grep.

---

## 🔑 Required Azure RBAC Roles / Permissions

| Principal | Permission | Scope | Why |
|---|---|---|---|
| The Terraform identity | **`Contributor`**, or a custom role with `Microsoft.DeviceUpdate/accounts/write` | The resource group | Creating and updating the account |
| The Terraform identity | `Microsoft.DeviceUpdate/accounts/read` | The account | Refresh, plan, and the existence check |
| The Terraform identity | `Microsoft.DeviceUpdate/accounts/delete` | The account | Destroy, and every SKU change |
| The Terraform identity | **`Microsoft.ManagedIdentity/userAssignedIdentities/assign/action`** | Each user-assigned identity | Only when `identity.type` includes `UserAssigned` |
| **The account's identity** | **`Storage Blob Data Contributor`** | The diagnostic storage account | Only when the sibling instance module enables diagnostics |

✅ **Plan access is not credential access.** Every input is a name, a region, an enum, a boolean or a Resource ID, and the computed attributes are the account ID, its hostname and its identity IDs — none secret. The sibling instance module is the opposite: it takes a storage account connection string.

⚠️ **`host_name` is emitted unredacted, deliberately.** It is an endpoint address, and reaching it still requires an Entra ID token. Redacting it would hide a value from plan review while protecting nothing.

---

## Azure Prerequisites

- **`Microsoft.DeviceUpdate` registered** on the subscription.
- **A region where Device Update is available** — not every region offers it, and the set changes, so this module does not restrict `location`.
- 🔴 **A private endpoint, if the default `public_network_access_enabled = false` is accepted.** Without one the account is unreachable by the Device Update service and its clients. This module does not create it.
- ⚠️ **Any user-assigned identities already created**, if `identity.type` includes `UserAssigned`.
- **A decision about the SKU before the first apply**, because changing it later is a replacement rather than a resize.

---

## 📁 Module Structure

```text
terraform-azurerm-iothub-device-update-account/
├── providers.tf    # required_version + pinned azurerm; no provider block
├── variables.tf    # 8 typed inputs, 11 validations
├── main.tf         # derived locals + the single azurerm_iothub_device_update_account.this
├── outputs.tf      # 21 outputs, none sensitive
├── README.md       # this file
├── SCOPE.md        # the cross-module contract
├── LICENSE         # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
}
```

> 🔒 The empty call disables public network access. Read `reachable_only_through_a_private_endpoint` before accepting it — this is the one default in the module that needs the network design to exist.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` → `name` |
| `location` | `string` | `terraform-azurerm-resource-group` → `location` |
| `identity.identity_ids` | `list(string)` | `terraform-azurerm-user-assigned-identity` → `id` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Account Resource ID | `terraform-azurerm-iothub-device-update-instance` → `device_update_account_id` |
| `host_name` | Data-plane hostname | A Device Update client |
| `identity_principal_id` | System-assigned principal ID | `terraform-azurerm-role-assignments` |
| `diverges_from_the_provider_default_on_public_network_access` | Derived | **Design review** |

---

## 📚 Example Library

<details><summary><strong>1 · Minimal account</strong></summary>

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
}
```

> ℹ️ `sku` defaults to `Standard` and `public_network_access_enabled` to `false`.

</details>

<details><summary><strong>2 · 🔒 The divergence from the provider default</strong></summary>

```hcl
output "closed_by_default" {
  value = module.device_update.diverges_from_the_provider_default_on_public_network_access
}

output "needs_a_private_endpoint" {
  value = module.device_update.reachable_only_through_a_private_endpoint
}
```

> 🔴 The provider defaults `public_network_access_enabled` to **`true`**; this module defaults it to **`false`**, because this suite's rule is that the empty call produces the closed resource. The consequence is real: with public access off, the account is reachable only over a private endpoint that this module does not create. Both facts are emitted so neither is a surprise.

</details>

<details><summary><strong>3 · Matching the provider instead</strong></summary>

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  public_network_access_enabled = true # the provider's default; typed on purpose
}
```

> 💡 The opt-out is one line, and `diverges_from_the_provider_default_on_public_network_access` then reads `false`. Typing it makes the choice visible in review rather than inherited silently.

</details>

<details><summary><strong>4 · A system-assigned identity</strong></summary>

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  identity = { type = "SystemAssigned" }
}

output "principal_to_grant_roles_to" {
  value = module.device_update.identity_principal_id
}
```

> 💡 Only a system-assigned identity populates `identity_principal_id`. That object ID is what a role assignment on the diagnostic storage account needs.

</details>

<details><summary><strong>5 · A user-assigned identity, and the rule the schema does not carry</strong></summary>

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  identity = {
    type         = "UserAssigned"
    # A user-assigned identity created elsewhere; its Resource ID is the value wanted here.
    identity_ids = [var.du_identity_id]
  }
}

# REJECTED at parse time - identity_ids omitted with a UserAssigned type:
#   identity = { type = "UserAssigned" }
```

> ⚠️ The provider documents this requirement in a note and raises it **while expanding the identity block at apply time**. There is no `ConflictsWith`, `RequiredWith` or `CustomizeDiff`, so the standing schema-level grep finds nothing — `the_identity_ids_rule_is_enforced_in_the_expand_path_not_the_schema` records that. This module moves the failure to parse time.

</details>

<details><summary><strong>6 · Both identity kinds at once</strong></summary>

```hcl
module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  identity = {
    type         = "SystemAssigned, UserAssigned"
    # A user-assigned identity created elsewhere; its Resource ID is the value wanted here.
    identity_ids = [var.du_identity_id]
  }
}
```

> ⚠️ Note the spelling: **comma, single space**. `"SystemAssigned,UserAssigned"` is rejected — by this module at parse time and by the provider's enum either way.

</details>

<details><summary><strong>7 · The free tier, and why it is not the default</strong></summary>

```hcl
module "device_update_dev" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-dev-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  sku = "Free"
}

output "on_free_tier" {
  value = module.device_update_dev.account_is_on_the_free_tier
}
```

> ⚠️ `Free` is the cheaper value, not the safer one. It carries platform limits this module cannot see, and because `sku` is force-new, outgrowing it means a **rebuild** rather than a resize. The provider's default of `Standard` is left alone deliberately: defaulting to `Free` would silently cap a production deployment.

</details>

<details><summary><strong>8 · 🔴 The SKU change that destroys the instances too</strong></summary>

```hcl
output "sku_change_is_a_rebuild" {
  value = module.device_update.changing_the_sku_replaces_the_account_and_its_instances
}
```

> 🔴 `sku` is force-new, and an instance cannot outlive its account — so changing the tier destroys the account *and* every `...-device-update-instance` under it. If the instances live in a different configuration, **the account's own plan will not show them being destroyed at all.** `lifecycle` blocks are not valid inside a `module` block, so a caller cannot add `prevent_destroy` here; where the account must not be destroyed, use a `CanNotDelete` management lock — remembering a lock prevents deletion, not replacement.

</details>

<details><summary><strong>9 · Region names are normalised</strong></summary>

```hcl
# Both produce location = "eastus":
#   location = "eastus"
#   location = "East US"
```

> ℹ️ The `location` output is lower-cased with spaces removed, so a display name and a slug compare equal. The value is deliberately **not** restricted to a closed list: Device Update is unavailable in some regions and the set changes, so a fixed list would reject legal input the moment Azure adds one.

</details>

<details><summary><strong>10 · Asserting the posture in review</strong></summary>

```hcl
check "device_update_is_not_publicly_reachable" {
  assert {
    condition     = !module.device_update.public_network_access_enabled
    error_message = "The Device Update account is reachable from the public internet."
  }
}

check "production_is_not_on_the_free_tier" {
  assert {
    condition     = !module.device_update.account_is_on_the_free_tier
    error_message = "This account is on the Free tier; outgrowing it forces a rebuild."
  }
}
```

</details>

<details><summary><strong>11 · Several accounts with `for_each`</strong></summary>

```hcl
locals {
  accounts = {
    "du-fleet-eastus"  = "eastus"
    "du-fleet-westus2" = "westus2"
  }
}

module "device_update_accounts" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"
  for_each = local.accounts

  name                = each.key
  resource_group_name = module.resource_group.name
  location            = each.value

  identity = { type = "SystemAssigned" }
}

output "account_ids" {
  value = { for k, m in module.device_update_accounts : k => m.id }
}
```

</details>

<details><summary><strong>12 · What an account does not do</strong></summary>

```hcl
output "no_updates_are_deployed" {
  value = module.device_update.creating_this_deploys_no_update_content
}
```

> 🔴 An account is the management surface. It imports no update image, defines no device group and starts no deployment — those are data-plane operations the provider does not expose. An account plus an instance establishes the service; not one device is updated by this configuration.

</details>

<details><summary><strong>13 · 🏗️ End-to-end composition</strong></summary>

An account with a system-assigned identity, the hub it will manage, a diagnostic storage account, the role assignment the identity needs, and the instance that ties them together.

```hcl
module "resource_group" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-iot-eastus"
  location = "eastus"
}

module "iothub" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub.git?ref=v1.0.0"

  name                = "iot-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
  sku                 = { name = "S1", capacity = 1 }
}

module "du_logs" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-storage-account.git?ref=v1.0.0"

  name                = "stdulogseastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location
}

module "device_update" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-account.git?ref=v1.0.0"

  name                = "du-fleet-eastus"
  resource_group_name = module.resource_group.name
  location            = module.resource_group.location

  identity = { type = "SystemAssigned" }

  tags = { environment = "prod", workload = "iot" }
}

# The account's identity needs blob DATA access to write diagnostics.
module "du_diagnostics_role" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-role-assignments.git?ref=v1.0.0"

  scope = module.du_logs.id

  role_assignments = {
    "du-to-logs" = {
      role_definition_name = "Storage Blob Data Contributor"
      principal_id         = module.device_update.identity_principal_id
    }
  }
}

module "device_update_instance" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-iothub-device-update-instance.git?ref=v1.0.0"

  name                     = "du-inst-prod"
  device_update_account_id = module.device_update.id
  iothub_id                = module.iothub.id

  diagnostic_enabled = true
  diagnostic_storage_account = {
    id                = module.du_logs.id
    connection_string = var.du_logs_connection_string # out of band
  }

  depends_on = [module.du_diagnostics_role]
}

check "diagnostics_actually_collect" {
  assert {
    condition     = module.device_update_instance.diagnostics_are_fully_configured
    error_message = "Diagnostics are half-configured: enabled without a destination, or vice versa."
  }
}

# Deliberately NOT re-emitted: the storage connection string. Only non-secret
# facts leave this configuration.
output "device_update_wiring" {
  value = {
    account_id  = module.device_update.id
    host_name   = module.device_update.host_name
    instance_id = module.device_update_instance.id
  }
}
```

> ⚠️ `public_network_access_enabled` is left at this module's default of `false`, so this composition assumes a private endpoint exists. Add `public_network_access_enabled = true` if it does not — the account is otherwise unreachable.
>
> 💡 `depends_on` orders the role assignment before the instance, but Azure role assignments take a few minutes to propagate, so a first apply can fail on timing and succeed on retry.

</details>

---

## 📥 Inputs

**Required (3):** `name`, `resource_group_name`, `location`.
**Optional (3):** `sku`, `public_network_access_enabled`, `identity`. **Tail (2):** `tags`, `timeouts`.

<details><summary><strong>Full input schemas</strong></summary>

| Name | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — | **Force-new.** 3–24 chars, alphanumerics and single hyphens |
| `resource_group_name` | `string` | — | **Force-new** |
| `location` | `string` | — | **Force-new.** Normalised; not restricted to a list |
| `sku` | `string` | `"Standard"` | **Force-new.** Exactly `Free` or `Standard` |
| `public_network_access_enabled` | `bool` | **`false`** | 🔴 **Diverges from the provider's `true`** |
| `identity` | `object({type, identity_ids})` | `null` | `identity_ids` required with `UserAssigned` |
| `tags` | `map(string)` | `{}` | Updates in place |
| `timeouts` | `object` | `null` | All four operations |

</details>

---

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Account Resource ID | Feeds the instance module |
| `name` / `resource_group_name` / `location` | Force-new identity | `location` normalised |
| `host_name` | Data-plane hostname | **Not sensitive, deliberately** |
| `sku` / `account_is_on_the_free_tier` | Billing tier | Force-new |
| `public_network_access_enabled` | As configured | Default `false` |
| `diverges_from_the_provider_default_on_public_network_access` | Derived | **Read this** |
| `reachable_only_through_a_private_endpoint` | Derived | **Prerequisite** |
| `identity_principal_id` / `identity_tenant_id` | System-assigned identity | `null` when none |
| `has_identity` / `uses_system_assigned_identity` / `uses_user_assigned_identity` / `identity_ids` | Derived | |
| `the_identity_ids_rule_is_enforced_in_the_expand_path_not_the_schema` | Constant `true` | |
| `changing_the_sku_replaces_the_account_and_its_instances` | Constant `true` | **Read this** |
| `creating_this_deploys_no_update_content` | Constant `true` | |
| `only_the_tags_and_network_and_identity_settings_update_in_place` | Constant `true` | |
| `accepts_no_credential` | Constant `true` | |

**No output is sensitive**, because nothing on this resource is a secret.

---

## 🧠 Architecture Notes

**The one secure default here has a prerequisite, and that is why it gets two outputs.** Flipping `public_network_access_enabled` to `false` is the suite's standing rule, and unlike most such flips it does not merely narrow access — it makes the account unreachable until a private endpoint exists. Announcing the divergence (`diverges_from_the_provider_default_on_public_network_access`) and its consequence (`reachable_only_through_a_private_endpoint`) separately keeps a reader from confusing "this is closed" with "this works".

**`sku` was examined and NOT flipped, for the opposite reason.** `Free` is cheaper, not safer, and its platform limits are invisible from here. Because the field is force-new, a deployment that outgrows the free tier faces a rebuild — so defaulting to it would be a cost decision made silently and paid for later.

**The identity rule lives in the expand path, which the standing grep cannot see.** The provider declares no `ConflictsWith`, `RequiredWith` or `CustomizeDiff`; the requirement is a documented note enforced when the block is expanded at apply time. This is now the clearest example in the family of why an empty cross-field grep means "no rule in the schema" rather than "no rule".

**Reading an unset `optional()` attribute yields `null`, not the fallback.** The three identity validations read `identity_ids` as `try(length(...), 0)` with the function **inside** the `try`, because `try(var.identity.identity_ids, [])` returns that `null` straight through and `length(null)` then fails as a condition-evaluation error rather than a validation failure. The fixture harness caught exactly that before it shipped.

**Two force-new fields carry very different costs.** Renaming the account is a rebuild of one record; changing its SKU is a rebuild of the account *and* every instance beneath it — and if those instances live elsewhere, the account's own plan never mentions them.

---

## 🧱 Design Principles

| Concern | This module's default | Opt-out | Why |
|---|---|---|---|
| Public network access | **`false`** (the provider says `true`) | set `true` | The empty call produces the closed resource. **Requires a private endpoint to be usable** |
| Billing tier | `"Standard"` (the provider's) | set `"Free"` | **Flip declined:** `Free` is cheaper, not safer, and outgrowing it forces a rebuild |
| Managed identity | `null` — none | supply an `identity` block | An identity is only needed for diagnostics or content access; creating one unasked is not harmless |
| `identity_ids` with `UserAssigned` | **Enforced at parse time** | none | Documented, and otherwise raised only at apply time |
| Identity spelling | **Closed, case- and space-sensitive** | none | `"SystemAssigned,UserAssigned"` is rejected by the provider too |
| `location` | **Not restricted** | — | Device Update is unavailable in some regions and the set moves; a closed list would reject legal input |

> 🔴 **One flip made, one flip declined, and both recorded.** This suite treats a default examined and deliberately left alone as a finding — `sku` stays `Standard` because the cheaper value is not the safer one.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin `?ref=v1.0.0`, never a branch. Plan-only — a human applies from CI.

---

## 🧪 Testing

`terraform validate` proves the configuration parses and the types line up. `terraform fmt -check` proves formatting. Neither fires a root-module variable validation — `terraform console` with a `.tfvars` file does, and that is how all **11** validations here were exercised, each confirmed by the line number it reported, with the count of condition-evaluation errors driven to **zero** — which is what surfaced the `try(length(...))` fix described above. Name bounds were tested at both 3 and 24 characters, and all three identity types in their passing and failing forms.

What only a real `plan` against Azure can exercise: that Device Update is available in the region, that each user-assigned identity exists, and whether a private endpoint makes the account reachable.

---

## 💬 Example Output

```text
id                                                          = "/subscriptions/.../providers/Microsoft.DeviceUpdate/accounts/du-fleet-eastus"
name                                                        = "du-fleet-eastus"
location                                                    = "eastus"
host_name                                                   = "du-fleet-eastus.api.adu.microsoft.com"
sku                                                         = "Standard"
account_is_on_the_free_tier                                 = false
public_network_access_enabled                               = false
diverges_from_the_provider_default_on_public_network_access  = true
reachable_only_through_a_private_endpoint                    = true
identity_principal_id                                       = "00000000-0000-0000-0000-000000000000"
uses_system_assigned_identity                                = true
changing_the_sku_replaces_the_account_and_its_instances      = true
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| The account is unreachable after apply | `public_network_access_enabled` defaults to `false` here | Create a private endpoint, or set it to `true` |
| `identity.identity_ids is required when...` | A `UserAssigned` type with no IDs | Supply them, or use `SystemAssigned` |
| `identity.type must be exactly...` | `"SystemAssigned,UserAssigned"` without the space | Use `"SystemAssigned, UserAssigned"` |
| `identity.identity_ids must be omitted...` | IDs supplied with a plain `SystemAssigned` | Azure creates that identity; there is no ID to pass |
| Plan wants to replace the account | `name`, `location`, `resource_group_name` or `sku` changed | All four are force-new |
| The instances disappeared | A SKU change replaced the account | Instances cannot outlive their account |
| `name must be between 3 and 24 characters` | Azure's own limit | Properly enforced by the provider here |
| `sku must be exactly "Free" or "Standard"` | Case matters | The provider compares case-sensitively |
| Devices are not receiving updates | An account deploys nothing | Import content and create a deployment out of band |

---

## 🔗 Related Docs

- Provider resource: [`azurerm_iothub_device_update_account`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/iothub_device_update_account)
- [What is Device Update for IoT Hub?](https://learn.microsoft.com/azure/iot-hub-device-update/understand-device-update)
- Sibling modules: `terraform-azurerm-iothub-device-update-instance`, `terraform-azurerm-iothub`, `terraform-azurerm-user-assigned-identity`, `terraform-azurerm-role-assignments`
- This module's `SCOPE.md`

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
