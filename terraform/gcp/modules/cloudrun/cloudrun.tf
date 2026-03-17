resource "google_cloud_run_v2_service" "notex" {
  name     = "${var.common.env}-${var.common.project}-${var.name}"
  location = var.common.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    max_instance_request_concurrency = var.max_concurrency
    containers {
      image   = "${var.common.region}-docker.pkg.dev/${var.common.project_id}/${var.common.env}-${var.common.project}-base/${var.image_name}:latest"
      command = var.command
      ports {
        name           = "http1"
        container_port = var.container_port
      }
      # volume_mounts {
      #   name       = "cloudsql"
      #   mount_path = "/cloudsql"
      # }
      resources {
        limits = {
          memory = var.container_memory
          cpu    = var.container_cpu
        }
      }
    }
    # vpc_access {
    #   connector = var.vpc_access_connector
    #   egress    = "PRIVATE_RANGES_ONLY"
    # }
    scaling {
      max_instance_count = var.container_max_number
      min_instance_count = var.container_min_number
    }
    # volumes {
    #   name = "cloudsql"
    #   cloud_sql_instance {
    #     instances = [var.sql_connection_name]
    #   }

    # }

  }


  traffic {
    percent = 100
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
  }
}

data "google_iam_policy" "noauth" {
  binding {
    role = "roles/run.invoker"
    members = [
      "allUsers",
    ]
  }
}

resource "google_cloud_run_service_iam_policy" "noauth" {
  location = google_cloud_run_v2_service.notex.location
  project  = google_cloud_run_v2_service.notex.project
  service  = google_cloud_run_v2_service.notex.name

  policy_data = data.google_iam_policy.noauth.policy_data
}
