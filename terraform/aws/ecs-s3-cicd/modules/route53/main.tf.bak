# =============================================================================
# ROUTE53 MODULE - DNS RECORD MANAGEMENT
# =============================================================================
# Module này tạo A record với ALIAS để trỏ đến target (ALB, CloudFront, etc.)
# Sử dụng cho cả API (ALB) và UI (CloudFront)

# =============================================================================
# DATA SOURCES
# =============================================================================
# Lấy thông tin hosted zone từ zone_id
data "aws_route53_zone" "this" {
  zone_id = var.hosted_zone_id
}

# =============================================================================
# DNS RECORDS
# =============================================================================
# Tạo A record với ALIAS record
# Ví dụ: record_name = "api" -> api.horoyoi-game.com
# Ví dụ: record_name = "ui" -> ui.horoyoi-game.com
resource "aws_route53_record" "a_alias" {
  zone_id = var.hosted_zone_id
  name    = var.record_name
  type    = "A"

  alias {
    name                   = var.target_dns_name    # DNS name của target (ALB hoặc CloudFront)
    zone_id                = var.target_zone_id     # Zone ID của target
    evaluate_target_health = false                  # Không cần health check cho ALIAS
  }
}