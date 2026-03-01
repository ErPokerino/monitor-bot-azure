resource "azurerm_storage_account" "main" {
  name                     = "sa${replace(var.app_name, "-", "")}${local.name_suffix}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_storage_share" "cache" {
  name                 = "pipeline-cache"
  storage_account_name = azurerm_storage_account.main.name
  quota                = 50
}
