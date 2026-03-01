output "app_url" {
  value = "https://ca-${var.app_name}-web.${azurerm_container_app_environment.main.default_domain}"
}

output "acr_login_server" {
  value = azurerm_container_registry.main.login_server
}

output "acr_name" {
  value = azurerm_container_registry.main.name
}

output "resource_group_name" {
  value = azurerm_resource_group.main.name
}
