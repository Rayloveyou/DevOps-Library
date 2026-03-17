
### Enable this block to Create the service account cloudbuild-sa if not exist ###
# resource "google_service_account" "cloudbuild_service_account" {
#   account_id   = "cloudbuild-sa"
#   display_name = "cloudbuild-sa"
#   description  = "Cloud build service account"
# }

# resource "google_project_iam_member" "act_as" {
#   project = local.common.project_id
#   role    = "roles/iam.serviceAccountUser"
#   #member  = "serviceAccount:${google_service_account.cloudbuild_service_account.email}"
    # member = "serviceAccount:${data.google_service_account.cloudbuild-sa.email}"
# }

# resource "google_project_iam_member" "build_pull_image" {
#   # lifecycle {
#   #   ignore_changes = all
#   # }
#   project = var.common.project
#   role    = "roles/artifactregistry.reader"
#   # member  = "serviceAccount:service-${var.common.project_number}@gcp-sa-cloudbuild.iam.gserviceaccount.com"
#   member = "serviceAccount:${data.google_service_account.cloudbuild-sa.email}"
# }
##############################


# module "cloudbuild" {
#   for_each = { for github in var.github_repos : github["name"] => github }
#   source   = "./modules/cloudbuild"
  
#   service_account = google_service_account.cloudbuild_service_account.id
#   name           = each.value.name
#   webhook_secret = module.secret_manager.webhook_secret_data
#   common         = local.common
#   github_branch  = each.value.github_branch
#   github_url     = each.value.github_url
#   secret_id      = module.secret_manager.webhook_secret_id
# }
