variable "app_name" {
  type        = string
  description = "Name of the application"
  default     = "monitor-bot"
}

variable "location" {
  type        = string
  description = "Azure Region"
  default     = "westeurope"
}

variable "smtp_host" {
  type        = string
  description = "SMTP Host for email notifications"
  default     = ""
}

variable "smtp_user" {
  type        = string
  description = "SMTP Username"
  default     = ""
}

variable "smtp_password" {
  type        = string
  description = "SMTP Password"
  sensitive   = true
  default     = ""
}

variable "gcp_sa_key_path" {
  type        = string
  description = "Path to the GCP Service Account JSON key file for Vertex AI access"
  default     = "gcp-sa-key.json"
}

variable "scheduler_cron" {
  type        = string
  description = "Cron expression for the pipeline schedule"
  default     = "0 8 * * 1" # Ogni lunedì alle 8:00
}

variable "db_tier" {
  type        = string
  description = "Database compute tier (Flexible Server)"
  default     = "B_Standard_B1ms"
}
