# ==========================================
# 3. PostgreSQL database (managed DBaaS on Render)
# ==========================================
resource "render_postgres" "db" {
  name          = var.db_instance_name
  plan          = "free"
  version       = "16"
  region        = var.region
  database_name = "pizzawsb"
  database_user = "wsbmerito"
}

# ==========================================
# 4. Web Service - pre-built Docker image pulled from GHCR (CaaS)
# ==========================================
resource "render_web_service" "app" {
  name              = var.service_name
  plan              = "free"
  region            = var.region
  health_check_path = "/health"

  runtime_source = {
    image = {
      image_url = var.image_url
      tag       = var.image_tag
    }
  }

  env_vars = {
    # Internal connection string of the database created above, with the prefix
    # rewritten to postgresql+psycopg2:// so SQLAlchemy uses the psycopg2-binary driver.
    DATABASE_URL = {
      value = replace(
        render_postgres.db.connection_info.internal_connection_string,
        "/^postgres(ql)?:/",
        "postgresql+psycopg2:"
      )
    }
    PORT = {
      value = "5000"
    }
    APP_VERSION = {
      value = var.app_version
    }
  }
}
