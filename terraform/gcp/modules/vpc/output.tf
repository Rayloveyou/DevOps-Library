output "vpc_network" {
  value = google_compute_network.vpc_network.id
}

output "vpc_subnetwork" {
  value = google_compute_subnetwork.public_subnet.id
}

output "vpc_subnetwork_name" {
  value = google_compute_subnetwork.public_subnet.name
}

output "self_link" {
  value = google_compute_network.vpc_network.self_link
}
output "private_vpc_connection" {
  value = google_service_networking_connection.private_vpc_connection
}
output "private_subnet_self_link" {
  value = google_compute_subnetwork.private_subnet.self_link
}