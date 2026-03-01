data "azurerm_client_config" "current" {}

# Managed Identity for Container Apps
resource "azurerm_user_assigned_identity" "aca" {
  name                = "id-aca-${var.app_name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
}

resource "azurerm_key_vault" "main" {
  name                        = "kv-${var.app_name}-${local.name_suffix}"
  location                    = azurerm_resource_group.main.location
  resource_group_name         = azurerm_resource_group.main.name
  enabled_for_disk_encryption = true
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false
  sku_name                    = "standard"

  # Access policy for the user running terraform
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    key_permissions    = ["Get", "List", "Create", "Delete", "Recover", "Purge", "Update"]
    secret_permissions = ["Get", "List", "Set", "Delete", "Recover", "Purge"]
  }

  # Access policy for the Container App Managed Identity
  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = azurerm_user_assigned_identity.aca.principal_id

    secret_permissions = ["Get", "List"]
  }
}

# DB Password
resource "azurerm_key_vault_secret" "db_password" {
  name         = "db-password"
  value        = random_password.db_password.result
  key_vault_id = azurerm_key_vault.main.id
}

# SMTP Password
resource "azurerm_key_vault_secret" "smtp_password" {
  count        = var.smtp_password != "" ? 1 : 0
  name         = "smtp-password"
  value        = var.smtp_password
  key_vault_id = azurerm_key_vault.main.id
}

# GCP SA Key JSON
resource "azurerm_key_vault_secret" "gcp_sa_key" {
  name         = "gcp-sa-key"
  value        = file(var.gcp_sa_key_path)
  key_vault_id = azurerm_key_vault.main.id
}
