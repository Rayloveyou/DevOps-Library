# Create SCm for apps
resource "google_secret_manager_secret" "app_secret" {
  for_each = var.secret_managers
  secret_id = "${var.common.env}-${var.common.project}-${each.key}"
  labels = {
    label = "${var.common.env}-${var.common.project}-${each.key}"
  }
  replication {
    auto {}
  }
}
