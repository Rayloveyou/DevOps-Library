#Nodepool IAM
resource "google_service_account" "k8s" {
  account_id   = "${var.cluster_name}-nodepool"
  display_name = "Service Account"
}

resource "google_project_iam_member" "node_pool" {
  project = var.common.project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${google_service_account.k8s.email}"
}

## IAM for ESO ##
resource "google_service_account" "external-secret" {

  account_id   = "${var.cluster_name}-external-secret"
  display_name = "Service Account"
}

resource "google_project_iam_binding" "external_secret_sa_token_creator" {

  project = var.common.project_id
  role    = "roles/secretmanager.admin"
  members = [
    # "serviceAccount:${google_service_account.external-secret.email}",
    "serviceAccount:cloudbuild-sa@notex-445302.iam.gserviceaccount.com",
    "serviceAccount:prod-chartx-external-secret@notex-445302.iam.gserviceaccount.com"
  ]
}
resource "google_project_iam_binding" "iam_service_account_policy" {

  project = var.common.project_id
  role    = "roles/secretmanager.admin"
  members = [
    # "serviceAccount:${google_service_account.external-secret.email}",
    "serviceAccount:cloudbuild-sa@notex-445302.iam.gserviceaccount.com",
    "serviceAccount:prod-chartx-external-secret@notex-445302.iam.gserviceaccount.com"
  ]
}

resource "google_service_account_iam_binding" "workload_identity_binding" {
  service_account_id = google_service_account.external-secret.id
  role               = "roles/iam.workloadIdentityUser"
  members            = ["serviceAccount:${var.common.project_id}.svc.id.goog[platform/${var.cluster_name}-eso]"]
}



resource "google_container_cluster" "primary" {
  name                = var.cluster_name
  location            = var.common.region
  deletion_protection = false


  # Remove default node pool since we'll manage them separately
  remove_default_node_pool = true
  initial_node_count       = 1
  gateway_api_config {
    channel = "CHANNEL_STANDARD"
  }
  # Network configuration
  network         = var.vpc_network_self_link
  subnetwork      = var.subnetwork_self_link
  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_ipv4_cidr_block  = ""
    services_ipv4_cidr_block = ""
  }
  # Enable workload identity
  workload_identity_config {
    workload_pool = "${var.common.project_id}.svc.id.goog"
  }

  addons_config {
    gcp_filestore_csi_driver_config {
      enabled = false
    }
    gce_persistent_disk_csi_driver_config {
      enabled = true
    }
    config_connector_config {
      enabled = false
    }
  }

  private_cluster_config {
    enable_private_endpoint = false
    enable_private_nodes    = true
    master_ipv4_cidr_block  = "10.20.10.0/28"
  }
}
# Common Node pool
resource "google_container_node_pool" "node_pools" {
  for_each = {
    for node_pool in var.node_pools : node_pool.name => node_pool
  }
  name     = each.value.name
  location = lookup(each.value, "region", var.common.region)
  cluster  = google_container_cluster.primary.name

  node_count     = lookup(each.value, "count", 1)
  node_locations = lookup(each.value, "node_locations", [])

  network_config {
    enable_private_nodes = lookup(each.value, "enable_private_nodes", false)
  }
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = lookup(each.value, "min_node_count", 1)
    max_node_count = lookup(each.value, "max_node_count", 1)
  }

  node_config {
    machine_type = lookup(each.value, "type", "e2-standard-2")
    disk_size_gb = lookup(each.value, "disk_size_gb", 40)
    disk_type    = lookup(each.value, "disk_type", "pd-balanced")
    spot         = lookup(each.value, "spot", false)
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    resource_labels = {
      goog-gke-node-pool-provisioning-model = lookup(each.value, "spot", false) ? "spot" : "on-demand"
    }

    dynamic "taint" {
      for_each = lookup(each.value, "taints", [])
      content {
        key    = taint.value.key
        value  = taint.value.value
        effect = taint.value.effect
      }

    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = lookup(each.value, "labels", {})

    tags = lookup(each.value, "tags", [])
  }
}

