# =============================================================================
# ROUTE53 MODULE VARIABLES
# =============================================================================

variable "hosted_zone_id" {
  description = "Public hosted zone ID của domain (ví dụ: horoyoi-game.com)"
  type        = string
}

variable "record_name" {
  description = "Tên record (ví dụ: 'api' -> api.horoyoi-game.com, 'ui' -> ui.horoyoi-game.com)"
  type        = string
}

variable "target_dns_name" {
  description = "DNS name của target (ALB: izakaya-be-alb-xxxxxxxx.us-east-1.elb.amazonaws.com, CloudFront: xxxxxxxxxxxxxx.cloudfront.net)"
  type        = string
}

variable "target_zone_id" {
  description = "Zone ID của target (ALB: Z35SXDOTRQ7X7K, CloudFront: Z2FDTNDATAQYW2)"
  type        = string
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags cho Route53 record (optional)"
}