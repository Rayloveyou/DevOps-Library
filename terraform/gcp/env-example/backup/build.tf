data "google_iam_policy" "serviceagent_secretAccessor" {
    binding {
        role = "roles/secretmanager.secretAccessor"
        members = ["serviceAccount:service-436887198268@gcp-sa-cloudbuild.iam.gserviceaccount.com"]
    }
}

resource "google_secret_manager_secret_iam_policy" "policy" {
#   project = google_secret_manager_secret.github_token_secret.project
#   secret_id = google_secret_manager_secret.github_token_secret.secret_id
#   policy_data = data.google_iam_policy.serviceagent_secretAccessor.policy_data
    project = var.common.project_id
    secret_id = var.secret_id
    policy_data = data.google_iam_policy.serviceagent_secretAccessor.policy_data
}


resource "google_cloudbuild_trigger" "webhook-config-trigger" {
  project = var.common.project_id
  location = var.common.region
  name        = "${var.common.env}-${var.common.project}-${var.name}"
  description = "acceptance test example webhook build trigger"
#   service_account = google_service_account.cloudbuild_service_account.id
  service_account = var.service_account
  
  webhook_config {
    secret = var.webhook_secret
  }

  source_to_build {
    uri       = "${var.github_url}"
    ref       = "refs/heads/${var.github_branch}"
    repo_type = "GITHUB"
  }

  git_file_source {
    path      = "cloudbuild.yaml"
    uri       = "${var.github_url}"
    revision  = "refs/heads/${var.github_branch}"
    repo_type = "GITHUB"
  }
}

output "name" {
  value = google_cloudbuild_trigger.webhook-config-trigger.webhook_config
}