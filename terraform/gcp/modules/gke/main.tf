resource "google_service_account" "k8s" {
  account_id   = "notex-gke"
  display_name = "Service Account"
}

# resource "google_project_iam_binding" "node_pool" {
#   project = var.common.project
#   role    = "roles/artifactregistry.reader"
#   members  = ["serviceAccount:${google_service_account.k8s.email}"]
# }

## IAM for ESO ##
resource "google_service_account" "external-secret" {
  lifecycle {
    ignore_changes = all
  }
  account_id   = "external-secret-sa"
  display_name = "Service Account"
}

resource "google_project_iam_binding" "external_secret_sa_token_creator" {
  lifecycle {
    ignore_changes = all
  }
  project = var.common.project_id
  role    = "roles/secretmanager.admin"
  members = [
    "serviceAccount:${google_service_account.external-secret.email}"
  ]
}
resource "google_project_iam_binding" "iam_service_account_policy" {
  lifecycle {
    ignore_changes = all
  }
  project = var.common.project_id
  role    = "roles/secretmanager.admin"
  members = ["serviceAccount:${google_service_account.external-secret.email}"]
}

resource "google_service_account_iam_binding" "workload_identity_binding" {
  lifecycle {
    ignore_changes = all
  }
  service_account_id = google_service_account.external-secret.id
  role               = "roles/iam.workloadIdentityUser"
  members            = ["serviceAccount:${var.common.project_id}.svc.id.goog[kube-system/notex-eso]"]
}



resource "google_container_cluster" "primary" {
  name                = "${var.common.env}-${var.common.project}-cluster"
  location            = var.common.region
  deletion_protection = false
  node_version        = "1.33.4-gke.1350000"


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

  # workload_identity_config {
  #     workload_pool = "${data.google_project.project.project_id}.svc.id.goog"
  # }
  # Enable network policy
  # network_policy {
  #   enabled  = true
  #   provider = "CALICO"
  # }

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
    master_ipv4_cidr_block  = "10.10.10.0/28"
  }
}
# Common Node pool
resource "google_container_node_pool" "common_nodes" {
  # lifecycle {
  #   ignore_changes = all
  # }
  name     = "common-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = var.node_locations
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 2
  }

  node_config {
    machine_type = "e2-standard-4"
    disk_size_gb = 30
    disk_type    = "pd-balanced"
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "common"
    }

    tags = ["notex"]
    # Enable workload identity
  }
}


# Application On-demand node pool
resource "google_container_node_pool" "primary_nodes" {
  # lifecycle {
  #   ignore_changes = all
  # }
  name     = "application-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  # node_count     = var.node_count_on_demand
  node_locations = var.node_locations
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 5
  }

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    taint {
      key    = "instance_type"
      value  = "application"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "application"
    }
    tags = ["notex"]


  }
}

# Sotaagent Qdrant
resource "google_container_node_pool" "qdrant_nodes" {
  name     = "qdrant-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_locations = ["us-central1-a"]

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Fixed 3 nodes for Qdrant
  initial_node_count = 1

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"

    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }
    taint {
      key    = "workload"
      value  = "qdrant"
      effect = "NO_SCHEDULE"
    }

    labels = {
      environment   = "production"
      workload_type = "qdrant"
    }

    # Service account with least privileges needed for backups to GCS
    service_account = google_service_account.k8s.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    tags = ["qdrant", "vector-db"]
  }
}

# Notex Qdrantj

resource "google_container_node_pool" "notex_qdrant_nodes" {
  name     = "notex-qdrant-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_locations = ["us-central1-a"]

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Fixed 3 nodes for Qdrant
  initial_node_count = 1

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"

    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }
    taint {
      key    = "workload"
      value  = "notex-qdrant"
      effect = "NO_SCHEDULE"
    }

    labels = {
      environment   = "production"
      workload_type = "notex-qdrant"
    }

    # Service account with least privileges needed for backups to GCS
    service_account = google_service_account.k8s.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    tags = ["qdrant", "vector-db"]
  }
}

#Redis
resource "google_container_node_pool" "redis_nodes" {
  name     = "redis-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_locations = ["us-central1-a"]

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  # Fixed 3 nodes for Redis
  initial_node_count = 1

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"

    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "workload"
      value  = "redis"
      effect = "NO_SCHEDULE"
    }

    labels = {
      environment   = "production"
      workload_type = "redis"
    }

    # Service account with least privileges needed for backups to GCS
    service_account = google_service_account.k8s.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    tags = ["redis", "in-memory-db"]
  }
}


# High performance node pool
resource "google_container_node_pool" "high_performance_nodes" {
  # lifecycle {
  #   ignore_changes = all
  # }
  name     = "high-performance-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = ["us-central1-a"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 2
  }

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "high-performance"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "high-performance"
    }
    tags = ["chatwow"]
  }
}

# chatwow-mini node pool
resource "google_container_node_pool" "chatwow_mini_nodes" {
  # lifecycle {
  #   ignore_changes = all
  # }
  name     = "chatwow-mini-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = ["us-central1-a", "us-central1-b"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 4
  }

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "chatwow-mini"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "chatwow-mini"
    }
    tags = ["chatwow-mini"]
  }
}

# notex-mini node pool
resource "google_container_node_pool" "notex_mini_nodes" {
  name     = "notex-mini-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 3
  node_locations = ["us-central1-a", "us-central1-b"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }

  node_config {
    machine_type = "n2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "notex-mini"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "notex-mini"
    }
    tags = ["notex-mini"]
  }
}

# notex-meeting-dev node pool
resource "google_container_node_pool" "notex_meeting_nodes" {
  name     = "dev-notex-meeting"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = ["us-central1-a"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 5
  }

  node_config {
    machine_type = "e2-custom-10-7168"
    disk_size_gb = 60
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "notex-meeting"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "dev"
      instance_type = "notex-meeting"
    }
    tags = ["notex-meeting"]
  }
}

# notex-meeting-prod node pool
resource "google_container_node_pool" "notex_meeting_prod_nodes" {
  name     = "notex-meeting-prod-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = ["us-central1-a", "us-central1-b"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 25
  }

  node_config {
    machine_type = "e2-custom-10-7168"
    disk_size_gb = 60
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "notex-meeting-prod"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "notex-meeting-prod"
    }
    tags = ["notex-meeting-prod"]
  }
}

resource "google_container_node_pool" "kafka" {
  name     = "kafka-node-pool"
  location = var.common.region
  cluster  = google_container_cluster.primary.name

  node_count     = 1
  node_locations = ["us-central1-a", "us-central1-b"]
  management {
    auto_repair  = true
    auto_upgrade = true
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }

  node_config {
    machine_type = "n2-standard-2"
    disk_size_gb = 50
    disk_type    = "pd-balanced"
    # Enable workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }
    resource_labels = {
      "goog-gke-node-pool-provisioning-model" = "on-demand"
    }

    taint {
      key    = "instance_type"
      value  = "kafka"
      effect = "NO_SCHEDULE"
    }
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
    service_account = google_service_account.k8s.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment   = "production"
      instance_type = "kafka"
    }
    tags = ["kafka"]
  }
}

# Managed controller On-demand node pool
# resource "google_container_node_pool" "managed_nodes" {
#   lifecycle {
#     ignore_changes = all
#   }
#   name     = "platform-node-pool"
#   location = var.common.region
#   cluster  = google_container_cluster.primary.name

#   node_count     = var.node_count_on_demand
#   node_locations = var.node_locations
#   management {
#     auto_repair  = true
#     auto_upgrade = true
#   }

#   autoscaling {
#     min_node_count = 1
#     max_node_count = 2
#   }

#   node_config {
#     machine_type = "e2-standard-4"
#     disk_size_gb = 30
#     disk_type    = "pd-balanced"
#     workload_metadata_config {
#       mode = "GKE_METADATA"
#     }

#     taint {
#       key    = "instance_type"
#       value  = "application"
#       effect = "NO_SCHEDULE"
#     }
#     # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles
#     service_account = google_service_account.k8s.email
#     oauth_scopes = [
#       "https://www.googleapis.com/auth/cloud-platform"
#     ]

#     labels = {
#       environment = "production"
#       instance_type   = "managed"
#     }

#     tags = ["notex"]
#     # Enable workload identity
#   }
# }


