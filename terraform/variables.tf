# ==========================================
# 2. Input variables
#    Secret values are provided in terraform.tfvars (NOT committed - see .gitignore)
# ==========================================

variable "render_api_key" {
  type        = string
  description = "Render API key (Account Settings -> API Keys)"
  sensitive   = true
}

variable "render_owner_id" {
  type        = string
  description = "Render owner / workspace ID (tea-... or usr-...)"
}

variable "region" {
  type        = string
  description = "Render region for all resources"
  default     = "frankfurt"
}

variable "db_instance_name" {
  type        = string
  description = "Name of the PostgreSQL instance in the Render dashboard (changing it = in-place update)"
  default     = "wsbpizza-pgdb2"
}

variable "service_name" {
  type        = string
  description = "Name of the Render Web Service"
  default     = "pizzawsb-app2"
}

variable "image_url" {
  type        = string
  description = "Docker image in GitHub Container Registry, e.g. ghcr.io/<github-user>/pizzawsb"
}

variable "image_tag" {
  type        = string
  description = "Docker image tag"
  default     = "latest"
}

variable "app_version" {
  type        = string
  description = "Value of the APP_VERSION environment variable shown in the app"
  default     = "1.0"
}
