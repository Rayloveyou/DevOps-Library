
## Discover the cloudbuild-sa if already exist ##
data "google_service_account" "cloudbuild-sa" {
  account_id = "cloudbuild-sa"
}
data "google_iam_policy" "serviceagent_secretAccessor" {
    binding {
        role = "roles/secretmanager.secretAccessor"
        members = ["serviceAccount:service-${var.common.project_number}@gcp-sa-cloudbuild.iam.gserviceaccount.com"]
    }
}


# resource "google_project_iam_member" "build_pull_image" {
#   # lifecycle {
#   #   ignore_changes = all
#   # }
#   project = var.common.project_id
#   role    = "roles/artifactregistry.reader"
#   # member  = "serviceAccount:service-${var.common.project_number}@gcp-sa-cloudbuild.iam.gserviceaccount.com"
#   member = "serviceAccount:${data.google_service_account.cloudbuild-sa.email}"
# }

resource "google_secret_manager_secret_iam_policy" "github_token_secret_policy" {
  project = var.common.project_id
  secret_id   = var.github_secret_name
  policy_data = data.google_iam_policy.serviceagent_secretAccessor.policy_data
}

## Create Github connection ##
resource "google_cloudbuildv2_connection" "sotalabs_connection" {
  location = var.common.region
  name     = "sota-agents"
  project = "notex-445302"
  
  github_config {
    app_installation_id = 59349775 ## github app id 
    authorizer_credential {
      oauth_token_secret_version = var.github_secret_version_id
    }
  }
  depends_on = [ google_secret_manager_secret_iam_policy.github_token_secret_policy ]
}

resource "google_cloudbuildv2_repository" "sotalabs-repo" {
  location          = var.common.region
  name              = var.repo_name
  parent_connection = google_cloudbuildv2_connection.sotalabs_connection.name
  remote_uri        = var.github_url
}

#Cloud Build triggers
resource "google_cloudbuild_trigger" "sotalabs_trigger" {
  location = var.common.region
  name     = var.repo_name

  repository_event_config {
    repository = google_cloudbuildv2_repository.sotalabs-repo.name
    push {
      branch = var.github_branch
    }
  }

  filename = "cloudbuild.yaml"

  # substitutions = var.env_prod_sotalabs_partner_portal

  # approval_config {
  #   approval_required = true
  # }
}

#cloudbuild-notify-slack
# module "cloudbuild-notify-slack" {
#   source = "./modules/cloudbuild-notify-slack"

#   topic             = "cloud-builds"
#   bucket_name       = "sotalabs-technologies-bucket-cloudfunction"
#   region            = var.common.region
#   function_name     = "notify-slack"
#   env_cloudfunction = var.env_function_notify_slack
# }
