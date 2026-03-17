variable "domain_name" {
  description = "Primary domain name for certificate"
  type        = string
}

variable "hosted_zone_id" {
  description = "Route53 hosted zone ID"
  type        = string
}

variable "subject_alternative_names" {
  description = "Additional domain names for certificate (SANs)"
  type        = list(string)
  default     = []
}