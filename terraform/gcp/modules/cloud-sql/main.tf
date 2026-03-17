
# PostgreSQL instance
resource "google_sql_database_instance" "postgresql" {
  name             = "${var.common.env}-${var.common.project}-${var.name}-postgresql"
  database_version = var.database_version.postgres-version
  region           = var.common.region

  depends_on = [var.private_vpc_connection]

  settings {
    tier = var.tier
    disk_size = var.disk_size
    availability_type = "REGIONAL"
    
    backup_configuration {
      enabled = true
    }

    ip_configuration {
      ipv4_enabled = false
      private_network     = var.self_link   # Reference to VPC network
      enable_private_path_for_google_cloud_services = true
    }
  }

  deletion_protection = var.deletion_protection
}

# Create default PostgreSQL database
resource "google_sql_database" "postgresql_default" {
  name     = "default"
  instance = google_sql_database_instance.postgresql.name
}

# PostgreSQL user
resource "google_sql_user" "postgresql_user" {
  name     = var.db_username
  instance = google_sql_database_instance.postgresql.name
  password = var.db_password
}