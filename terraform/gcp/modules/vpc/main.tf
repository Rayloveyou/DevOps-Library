# VPC Network
resource "google_compute_network" "vpc_network" {
  project                 = var.common.project_id
  name                    = "${var.common.env}-${var.common.project}-vpc"
  auto_create_subnetworks = false
  routing_mode           = "REGIONAL"
  
  description            = "Main VPC network for ${var.common.env}-${var.common.project} environment"
}

# Subnet
resource "google_compute_subnetwork" "public_subnet" {
  name          = "${var.common.env}-${var.common.project}-public-subnet"
  project       = var.common.project_id
  region        = var.common.region
  network       = google_compute_network.vpc_network.id
  ip_cidr_range = var.ip_cidr_range_public
}

resource "google_compute_subnetwork" "private_subnet" {
  name          = "${var.common.env}-${var.common.project}-private-subnet"
  project       = var.common.project_id
  region        = var.common.region
  network       = google_compute_network.vpc_network.id
  ip_cidr_range = var.ip_cidr_range_private
  private_ip_google_access = true
}

# Cloud Router
resource "google_compute_router" "router" {
  name    = "${var.common.env}-${var.common.project}-router"
  region  = var.common.region
  network = google_compute_network.vpc_network.id
}

# NAT Gateway
resource "google_compute_router_nat" "nat" {
  name                               = "${var.common.env}-${var.common.project}-nat"
  router                            = google_compute_router.router.name
  region                            = var.common.region
  nat_ip_allocate_option           = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"
  
  subnetwork {
    name                    = google_compute_subnetwork.private_subnet.id
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }
}

resource "google_compute_global_address" "private_ip_address" {
  provider      = google-beta
  project       = var.common.project_id
  name          = var.global_address_name
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc_network.id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  provider = google-beta

  network                 = google_compute_network.vpc_network.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
}

provider "google-beta" {
  region = "asia-northeast1"
  zone   = "asia-northeast1-a"
}

