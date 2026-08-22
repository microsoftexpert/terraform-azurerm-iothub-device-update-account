locals {
  name                = trimspace(var.name)
  resource_group_name = trimspace(var.resource_group_name)
  location            = lower(replace(trimspace(var.location), " ", ""))

  # The FUNCTION goes inside the try, not the attribute reference: identity_ids is an unset
  # optional() attribute when omitted, so reading it yields null rather than erroring, and
  # try(var.identity.identity_ids, []) would return that null straight through.
  identity_ids = try([for i in var.identity.identity_ids : trimspace(i)], [])

  has_identity                = var.identity != null
  uses_system_assigned        = var.identity != null && strcontains(var.identity.type, "SystemAssigned")
  uses_user_assigned          = var.identity != null && strcontains(var.identity.type, "UserAssigned")
  account_is_on_the_free_tier = var.sku == "Free"

  # The provider defaults public network access to true; this module defaults it to false.
  diverges_from_the_provider_default_on_public_network_access = !var.public_network_access_enabled
  reachable_only_through_a_private_endpoint                   = !var.public_network_access_enabled
}

resource "azurerm_iothub_device_update_account" "this" {
  name                = local.name
  resource_group_name = local.resource_group_name
  location            = local.location

  sku                           = var.sku
  public_network_access_enabled = var.public_network_access_enabled

  dynamic "identity" {
    for_each = var.identity == null ? [] : [var.identity]
    content {
      type         = identity.value.type
      identity_ids = length(local.identity_ids) > 0 ? local.identity_ids : null
    }
  }

  tags = var.tags

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
