resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  name_suffix = random_string.suffix.result
  rg_name     = "rg-${var.app_name}-${local.name_suffix}"
}

resource "azurerm_resource_group" "main" {
  name     = local.rg_name
  location = var.location
}
