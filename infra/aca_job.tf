resource "azurerm_container_app_job" "pipeline" {
  name                         = "caj-${var.app_name}-pipe"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  location                     = azurerm_resource_group.main.location
  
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

  schedule_trigger_config {
    cron_expression          = var.scheduler_cron
    parallelism              = 1
    replica_completion_count = 1
  }

  replica_timeout_in_seconds = 3600 # 1 ora (come in GCP)

  template {
    container {
      name   = "pipeline"
      image  = "${azurerm_container_registry.main.login_server}/${var.app_name}:latest"
      cpu    = 2.0
      memory = "4.0Gi"

      command = [
        "/bin/sh",
        "-c",
        "printenv GCP_SA_KEY_JSON > /tmp/gcp_key.json && export GOOGLE_APPLICATION_CREDENTIALS=/tmp/gcp_key.json && exec uv run monitor-job"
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

    volume {
      name         = "cache-volume"
      storage_name = azurerm_container_app_environment_storage.cache.name
      storage_type = "AzureFile"
    }
  }
}