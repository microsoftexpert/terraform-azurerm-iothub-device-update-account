variable "name" {
  description = <<-EOT
    Name of the Device Update account. Force-new.

    Azure's rule, which the provider enforces properly here: 3 to 24 characters, alphanumerics and
    single hyphens, beginning with an alphanumeric, with no consecutive hyphens.
  EOT
  type        = string

  validation {
    condition     = length(trimspace(var.name)) >= 3 && length(trimspace(var.name)) <= 24
    error_message = "name must be between 3 and 24 characters long."
  }

  validation {
    condition     = can(regex("^[A-Za-z0-9]+(-[A-Za-z0-9]+)*$", trimspace(var.name)))
    error_message = "name must start with an alphanumeric character, may contain only alphanumerics and hyphens, and may not contain consecutive hyphens."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group holding the Device Update account. Force-new."
  type        = string

  validation {
    condition     = length(trimspace(var.resource_group_name)) > 0
    error_message = "resource_group_name must not be empty or whitespace."
  }

  validation {
    condition     = !can(regex("/", var.resource_group_name))
    error_message = "resource_group_name must be a NAME, not a Resource ID - the value contains a slash."
  }
}

variable "location" {
  description = <<-EOT
    Azure region for the Device Update account. Force-new.

    This library targets US regions in its examples, but the value is not restricted here: Device
    Update is not available in every region, and the set changes, so a closed list would reject
    legal input the moment Azure adds a region.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", lower(replace(trimspace(var.location), " ", ""))))
    error_message = "location must be an Azure region name such as \"eastus\" or \"East US\". Display names with spaces are accepted and normalised."
  }
}

variable "sku" {
  description = <<-EOT
    Billing tier for the account. One of "Free" or "Standard". Defaults to "Standard", matching the
    provider. FORCE-NEW - changing the tier replaces the account and every instance under it.

    Left at the provider's default deliberately. "Free" is the cheaper value, not the safer one,
    and it carries platform limits this module cannot see; defaulting to it would silently cap a
    production deployment. Cost is the caller's decision, and account_is_on_the_free_tier reports
    which was chosen.
  EOT
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Free", "Standard"], var.sku)
    error_message = "sku must be exactly \"Free\" or \"Standard\". The comparison is case-sensitive; \"standard\" and \"FREE\" are both rejected by the provider."
  }
}

variable "public_network_access_enabled" {
  description = <<-EOT
    Whether the account is reachable over the public internet. Defaults to FALSE in this module,
    which DIVERGES from the provider's default of true.

    This suite's rule is that the empty call produces the closed resource and the caller types the
    extra characters to open it. The divergence is deliberate and is reported through
    diverges_from_the_provider_default_on_public_network_access, so it cannot be mistaken for the
    provider's behaviour.

    Read this before accepting the default: with public access disabled, the account and its
    instances are reachable only through a private endpoint. If none is in place, the Device Update
    service and its clients cannot reach the account - so this is a default that requires the
    network design to exist, not one that works everywhere. Set it to true to match the provider.
  EOT
  type        = bool
  default     = false
}

variable "identity" {
  description = <<-EOT
    Managed identity for the account. Optional; defaults to null, meaning no identity.

      type         = "SystemAssigned" | "UserAssigned" | "SystemAssigned, UserAssigned"
      identity_ids = user-assigned identity Resource IDs

    identity_ids is REQUIRED whenever type includes UserAssigned, and must be omitted or empty
    otherwise. The provider documents this and enforces it while expanding the block at apply time;
    this module rejects it at parse time instead.

    Note the exact spelling of the combined value: "SystemAssigned, UserAssigned", with a comma and
    a single space. Any other spacing is rejected.
  EOT
  type = object({
    type         = string
    identity_ids = optional(list(string))
  })
  default = null

  validation {
    condition     = var.identity == null ? true : contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], var.identity.type)
    error_message = "identity.type must be exactly \"SystemAssigned\", \"UserAssigned\" or \"SystemAssigned, UserAssigned\" - note the comma and single space in the combined value."
  }

  # Each of the three checks below reads identity_ids through try() with the FUNCTION INSIDE the
  # try, not the attribute reference. identity_ids is an unset optional() attribute when omitted,
  # and reading it then yields null rather than raising an error - so try(var.identity.identity_ids,
  # []) returns null, and length(null) fails as a condition-evaluation error rather than as a
  # validation failure. try(length(...), 0) catches that correctly.
  validation {
    condition = var.identity == null ? true : (
      strcontains(var.identity.type, "UserAssigned") ? try(length(var.identity.identity_ids), 0) > 0 : true
    )
    error_message = "identity.identity_ids is required when identity.type includes UserAssigned. The provider documents this and raises it while expanding the identity block at apply time; this module rejects it earlier."
  }

  validation {
    condition = var.identity == null ? true : (
      var.identity.type == "SystemAssigned" ? try(length(var.identity.identity_ids), 0) == 0 : true
    )
    error_message = "identity.identity_ids must be omitted or empty when identity.type is \"SystemAssigned\". A system-assigned identity is created by Azure and has no Resource ID to supply."
  }

  validation {
    condition = var.identity == null ? true : try(alltrue([
      for i in var.identity.identity_ids :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]ManagedIdentity/userAssignedIdentities/[^/]+$", trimspace(i)))
    ]), true)
    error_message = "Every entry in identity.identity_ids must be a full user-assigned managed identity Resource ID ending in /providers/Microsoft.ManagedIdentity/userAssignedIdentities/<name>."
  }
}

variable "tags" {
  description = "Tags applied to the Device Update account. Updates in place."
  type        = map(string)
  default     = {}
}

variable "timeouts" {
  description = <<-EOT
    Optional per-operation timeouts. All four operations are supported on this resource.

    Object-type conversion silently discards keys that are not declared here, so a misspelled key
    is dropped without an error.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null

  validation {
    condition = var.timeouts == null ? true : alltrue([
      for v in compact([
        try(var.timeouts.create, null),
        try(var.timeouts.read, null),
        try(var.timeouts.update, null),
        try(var.timeouts.delete, null),
      ]) : can(regex("^[0-9]+([.][0-9]+)?(s|m|h)$", v))
    ])
    error_message = "Each timeouts value must be a Go duration such as \"30m\", \"5m\" or \"1h\". Values like \"30 minutes\" are rejected."
  }
}
