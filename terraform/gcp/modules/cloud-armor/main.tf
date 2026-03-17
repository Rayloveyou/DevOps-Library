resource "google_compute_security_policy" "this" {
  name = var.name
  type = "CLOUD_ARMOR"

  # Your custom allow rule
  rule {
    priority    = var.priority
    action      = "allow"
    description = "Allow IPs"

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = var.src_ip_ranges
      }
    }
  }

  # Required default rule
  rule {
    priority    = 2147483647
    description = "Default deny rule"
    action      = "deny(403)"

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }
}
