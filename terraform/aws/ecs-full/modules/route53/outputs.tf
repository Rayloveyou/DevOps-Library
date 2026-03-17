# =============================================================================
# ROUTE53 MODULE OUTPUTS
# =============================================================================

# FQDN hoàn chỉnh của record
# Ví dụ: api.horoyoi-game.com hoặc ui.horoyoi-game.com
output "fqdn" {
  description = "Fully Qualified Domain Name của record"
  value       = "${var.record_name}.${data.aws_route53_zone.this.name}"
}

# Thông tin target mà record trỏ đến
output "alias_target" {
  description = "Thông tin target của ALIAS record"
  value       = {
    name    = var.target_dns_name    # DNS name của target
    zone_id = var.target_zone_id     # Zone ID của target
  }
}