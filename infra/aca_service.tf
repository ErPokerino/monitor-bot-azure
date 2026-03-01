resource "azurerm_container_app" "web" {
  name                         = "ca-${var.app_name}-web"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aca.id]
  }

  registry {
    server   = azurerm_container_registry.main.login_server
    identity = azurerm_user_assigned_identity.aca.id
  }

  secret {
    name                = "db-password"
    key_vault_secret_id = azurerm_key_vault_secret.db_password.versionless_id
    identity            = azurerm_user_assigned_identity.aca.id
  }

  secret {
    name                = "gcp-sa-key"
    key_vault_secret_id = azurerm_key_vault_secret.gcp_sa_key.versionless_id
    identity            = azurerm_user_assigned_identity.aca.id
  }

  dynamic "secret" {
    for_each = var.smtp_password != "" ? [1] : []
    content {
      name                = "smtp-password"
      key_vault_secret_id = azurerm_key_vault_secret.smtp_password[0].versionless_id
      identity            = azurerm_user_assigned_identity.aca.id
    }
  }

  ingress {
    allow_insecure_connections = false
    external_enabled           = true
    target_port                = 8080
    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = 1
    max_replicas = 2

    volume {
      name         = "cache-volume"
      storage_name = azurerm_container_app_environment_storage.cache.name
      storage_type = "AzureFile"
    }

    container {
      name   = "web"
      image  = "${azurerm_container_registry.main.login_server}/${var.app_name}:latest"
      cpu    = 1.0
      memory = "2.0Gi"

      command = [
        "/bin/sh",
        "-c",
        "printenv GCP_SA_KEY_JSON > /tmp/gcp_key.json && export GOOGLE_APPLICATION_CREDENTIALS=/tmp/gcp_key.json && exec uv run uvicorn monitor_bot.app:app --host 0.0.0.0 --port 8080"
      ]
      
      volume_mounts {
        name = "cache-volume"
        path = "/app/output/.cache"
      }

      env {
        name        = "GCP_SA_KEY_JSON"
        secret_name = "gcp-sa-key"
      }
      env {
        name  = "DATABASE_URL"
        value = "postgresql+asyncpg://appadmin:${random_password.db_password.result}@${azurerm_postgresql_flexible_server.main.fqdn}/opportunity_radar"
      }
      env {
        name  = "GCP_PROJECT_ID"
        value = jsondecode(file(var.gcp_sa_key_path)).project_id
      }
      env {
        name  = "GCP_REGION"
        value = "europe-west1" 
      }
      env {
        name  = "ENV"
        value = "production"
      }
      env {
        name  = "LOG_TO_FILE"
        value = "0"
      }
      env {
        name  = "APP_URL"
        value = "https://ca-${var.app_name}-web.${azurerm_container_app_environment.main.default_domain}"
      }

      dynamic "env" {
        for_each = var.smtp_host != "" ? [1] : []
        content {
          name  = "SMTP_HOST"
          value = var.smtp_host
        }
      }
      dynamic "env" {
        for_each = var.smtp_user != "" ? [1] : []
        content {
          name  = "SMTP_USER"
          value = var.smtp_user
        }
      }
      dynamic "env" {
        for_each = var.smtp_password != "" ? [1] : []
        content {
          name        = "SMTP_PASSWORD"
          secret_name = "smtp-password"
        }
      }
    }
  }
}