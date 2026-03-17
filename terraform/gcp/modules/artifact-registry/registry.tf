resource "google_artifact_registry_repository" "registry" {
  for_each      = var.container_repo
  location      = var.common.region
  repository_id = "${var.common.env}-${var.common.project}-${each.key}"
  description   = "${var.common.project} docker repository"
  format        = "DOCKER"
}