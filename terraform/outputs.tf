# ==========================================
# 5. Outputs
# ==========================================
output "service_id" {
  description = "Render Web Service ID"
  value       = render_web_service.app.id
}

output "service_url" {
  description = "Public application URL"
  value       = render_web_service.app.url
}

output "database_id" {
  description = "Render PostgreSQL ID"
  value       = render_postgres.db.id
}

output "database_internal_url" {
  description = "Internal PostgreSQL URL (used by the Web Service)"
  value       = render_postgres.db.connection_info.internal_connection_string
  sensitive   = true
}

output "database_external_url" {
  description = "External PostgreSQL URL (for VS Code / psql)"
  value       = render_postgres.db.connection_info.external_connection_string
  sensitive   = true
}
