resource "google_service_account" "notex" {
  account_id   = "${var.common.env}-${var.name}-sa"
  display_name = "${var.common.env}-${var.name}-Service Account"
}

#static IP 

resource "google_compute_address" "static-ip" {
  name = "${var.common.env}-${var.common.project}-${var.name}-static-ip"
}

#GCE
resource "google_compute_instance" "notex" {
  name         = "${var.common.env}-${var.common.project}-${var.name}"
  machine_type = var.gce_type
  zone         = var.subnet_zone
  allow_stopping_for_update = true

  tags = [ "${var.name}" ]
  metadata_startup_script = var.user_data

  metadata = {
    ssh-keys = var.ssh_key
  }
  boot_disk {
    initialize_params {
      image = var.gce_os
      size = var.gce_disk_size
      type = var.gce_disk_type
      labels = {
        app = "${var.common.project}"
      }
    }
  }

  network_interface {
    network = var.vpc_network
    subnetwork = var.vpc_subnetwork
    access_config {
      network_tier = "PREMIUM"
      nat_ip = "${google_compute_address.static-ip.address}"
    }
  }

  service_account {
    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles.
    email  = google_service_account.notex.email
    scopes = ["cloud-platform"]
  }
}

##allow SSH from Sotatek
resource "google_compute_firewall" "notex" {
  name    = "${var.common.env}-${var.name}-ingress-ssh"
  network = var.vpc_network

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  direction = "INGRESS"
  target_tags = ["${var.name}"]
  source_ranges = ["14.224.130.250/32", "222.252.28.142/32", "123.24.142.251/32"] #Sotatek 
}


##allow CIDR block IP ( Optional )
resource "google_compute_firewall" "optional" {
  for_each = var.allowed_cidr_blocks
  name    = "${var.common.env}-${var.name}-ingress-${each.key}"
  network = var.vpc_network

  allow {
    protocol = "tcp"
    ports    = [each.key]
  }

  direction = "INGRESS"
  target_tags = ["${var.name}"]
  source_ranges = each.value
}


resource "google_compute_firewall" "egress" {
  name    = "${var.common.env}-${var.name}-egress-fw"
  network = var.vpc_network

  allow {
    protocol = "all"
  }
  
  direction = "EGRESS"
  destination_ranges = ["0.0.0.0/0"]
}


output "service_account" {
  value = google_service_account.notex.account_id
}