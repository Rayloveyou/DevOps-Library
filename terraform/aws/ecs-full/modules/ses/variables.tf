variable "domain" {
  description = "Domain or subdomain to verify with SES (e.g., dev.horoyoi-game.com)"
  type        = string
}

variable "zone_id" {
  description = "Route53 hosted zone ID for creating DNS records"
  type        = string
}

variable "mail_from_subdomain" {
  description = "Subdomain prefix for MAIL FROM (e.g., mail -> mail.dev.horoyoi-game.com)"
  type        = string
  default     = "mail"
}

variable "enable_mail_from" {
  description = "Whether to configure custom MAIL FROM domain"
  type        = bool
  default     = true
}

variable "ttl" {
  description = "TTL for Route53 records"
  type        = number
  default     = 600
}

variable "tags" {
  description = "Tags to apply to resources where supported"
  type        = map(string)
  default     = {}
}
