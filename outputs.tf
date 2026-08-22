output "id" {
  value       = azurerm_iothub_device_update_account.this.id
  description = "The account's Resource ID. Emitted first, and the value the instance module takes as device_update_account_id."
}

output "name" {
  value       = local.name
  description = "The account's name, trimmed. Force-new."
}

output "resource_group_name" {
  value       = local.resource_group_name
  description = "The resource group holding the account. Force-new."
}

output "location" {
  value       = local.location
  description = "The account's region, normalised to lower case with spaces removed, so East US and eastus produce the same value. Force-new."
}

output "host_name" {
  value       = azurerm_iothub_device_update_account.this.host_name
  description = "The account's data-plane hostname, computed by Azure. Not a secret and deliberately not marked sensitive: it is an endpoint address, and reaching it still requires an Entra ID token. Redacting it would hide a value from plan review while protecting nothing."
}

output "sku" {
  value       = var.sku
  description = "The billing tier, Free or Standard. FORCE-NEW - changing it replaces the account and every instance beneath it."
}

output "account_is_on_the_free_tier" {
  value       = local.account_is_on_the_free_tier
  description = "True when sku is Free. The free tier carries platform limits this module cannot see, and moving off it later REPLACES the account rather than upgrading it, so a deployment that outgrows Free faces a rebuild rather than a resize."
}

output "public_network_access_enabled" {
  value       = var.public_network_access_enabled
  description = "Whether the account is reachable over the public internet. Defaults to false in this module, which is NOT the provider's default."
}

output "diverges_from_the_provider_default_on_public_network_access" {
  value       = local.diverges_from_the_provider_default_on_public_network_access
  description = "True whenever public_network_access_enabled is false, which is this module's default and the OPPOSITE of the provider's. Emitted so the divergence is visible rather than surprising: a reader comparing this configuration against the provider documentation will find them disagreeing, and this says which is which. Set public_network_access_enabled = true to match the provider."
}

output "reachable_only_through_a_private_endpoint" {
  value       = local.reachable_only_through_a_private_endpoint
  description = "True when public network access is disabled, and a prerequisite rather than a reassurance. With it disabled the account is reachable only over a private endpoint, which this module does not create - so unless one exists, the Device Update service and its clients cannot reach the account at all. This is the one secure default in this module that requires the surrounding network design to already be in place."
}

output "identity_principal_id" {
  value       = try(azurerm_iothub_device_update_account.this.identity[0].principal_id, null)
  description = "Principal ID of the account's SYSTEM-assigned identity, or null when none is configured. This is the object ID to grant roles to - most usefully Storage Blob Data Contributor on the diagnostic storage account the instance module points at."
}

output "identity_tenant_id" {
  value       = try(azurerm_iothub_device_update_account.this.identity[0].tenant_id, null)
  description = "Tenant ID of the account's system-assigned identity, or null when none is configured."
}

output "has_identity" {
  value       = local.has_identity
  description = "True when an identity block was supplied at all. Distinguishes no identity from an identity whose principal_id is not yet known, which both read as null on identity_principal_id during a plan."
}

output "uses_system_assigned_identity" {
  value       = local.uses_system_assigned
  description = "True when identity.type includes SystemAssigned. Only a system-assigned identity populates identity_principal_id; a user-assigned one is referenced by the Resource IDs the caller already holds."
}

output "uses_user_assigned_identity" {
  value       = local.uses_user_assigned
  description = "True when identity.type includes UserAssigned, in which case identity_ids was required and this module enforced that at parse time."
}

output "identity_ids" {
  value       = local.identity_ids
  description = "The user-assigned identity Resource IDs supplied, trimmed, or an empty list. Never null, so a consumer can iterate it without a guard."
}

output "the_identity_ids_rule_is_enforced_in_the_expand_path_not_the_schema" {
  value       = true
  description = "Constant true, and the reason the standing cross-field grep finds nothing here. The provider declares no ConflictsWith, RequiredWith or CustomizeDiff for the identity block - the requirement that identity_ids accompany a UserAssigned type is documented in a note and raised while expanding the block at apply time. An empty schema-level grep means there is no rule IN THE SCHEMA, not that there is no rule."
}

output "changing_the_sku_replaces_the_account_and_its_instances" {
  value       = true
  description = "Constant true, and the most expensive change available here. sku is force-new, so moving between Free and Standard destroys the account - and every device-update instance beneath it goes with it, because an instance cannot outlive its account. Nothing in a plan for the ACCOUNT shows those instances being destroyed unless they live in the same configuration."
}

output "creating_this_deploys_no_update_content" {
  value       = true
  description = "Constant true. A Device Update account is the management surface: it holds instances, and instances link to IoT hubs. It imports no update image, defines no device group, and starts no deployment - all of which are data-plane operations the provider does not expose. An account and an instance together establish the service; they do not update a single device."
}

output "only_the_tags_and_network_and_identity_settings_update_in_place" {
  value       = true
  description = "Constant true. name, resource_group_name, location and sku are all force-new; tags, public_network_access_enabled and the identity block update in place, which is why the timeouts block carries all four operations."
}

output "accepts_no_credential" {
  value       = true
  description = "Constant true. Every input is a name, a region, an enum, a boolean or a Resource ID, and the computed attributes are the account ID, its hostname and its identity IDs - none of them secret. Plan access to this module is not credential access. The sibling instance module is the opposite: it takes a storage account connection string."
}
