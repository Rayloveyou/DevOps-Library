module "lb-http" {
  source  = "GoogleCloudPlatform/lb-http/google//modules/serverless_negs"
  version = "~> 6.3"
  name    = "${var.common.env}-${var.common.project}-${var.name}-lb"
  project = var.common.project_id

  ssl                             = var.ssl
  managed_ssl_certificate_domains = [var.domain]
  https_redirect                  = var.ssl
  labels                          = { "example-label" = "cloud-run-example" }

  backends = {
    notex = {
      description = null
      groups = [
        {
          group = google_compute_region_network_endpoint_group.serverless_neg.id
        }
      ]
      enable_cdn              = false
      edge_security_policy    = null
      security_policy         = null
      custom_request_headers  = null
      custom_response_headers = null

      iap_config = {
        enable               = false
        oauth2_client_id     = ""
        oauth2_client_secret = ""
      }
      log_config = {
        enable      = false
        sample_rate = null
      }
      protocol         = null
      port_name        = null
      compression_mode = null
    }
  }
}

resource "google_compute_region_network_endpoint_group" "serverless_neg" {
  provider              = google-beta
  name                  = "serverless-neg"
  network_endpoint_type = "SERVERLESS"
  region                = var.common.region
  cloud_run {
    service = google_cloud_run_service.notex.name
  }
}


# resource "google_cloud_run_service_iam_member" "public-access" {
#   location = google_cloud_run_service.notex.location
#   project  = google_cloud_run_service.notex.project
#   service  = google_cloud_run_service.notex.name
#   role     = "roles/run.invoker"
#   member   = "allUsers"
# }
# [END cloudloadbalancing_ext_http_cloudrun]
