resource "google_redis_instance" "redis" {
  name               = "${var.common.env}-${var.common.project}-${var.name}-redis"
  tier               = var.tier
  memory_size_gb     = var.memory_size_gb
  redis_version      = var.redis_version
  connect_mode       = var.connect_mode
  authorized_network = var.authorized_network
}

resource "google_compute_global_address" "private_ip_address" {
  lifecycle {
    ignore_changes = all
  }
  name          = "${var.common.env}-${var.common.project}-redis-ip"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = var.vpc_network
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = var.vpc_network
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
}

######## REDIS NOTEX-MINI ########
resource "google_redis_instance" "redis_secondary" {
  name               = "notex-mini-redis"
  tier               = var.tier
  memory_size_gb     = var.memory_size_gb
  redis_version      = var.redis_version
  connect_mode       = var.connect_mode
  authorized_network = var.authorized_network
}

resource "google_compute_global_address" "private_ip_address_secondary" {
  name          = "notex-mini-redis-ip-secondary"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = var.vpc_network

  lifecycle {
    ignore_changes = all
  }
}

resource "google_service_networking_connection" "private_vpc_connection_secondary" {
  network                 = var.vpc_network
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address_secondary.name]
}
