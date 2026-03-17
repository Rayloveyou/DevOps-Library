variable "project" {
  description = "The project name"
  type        = string
  default     = "Genesis"
}

variable "name" {
  description = "Bucket name"
  type        = string
  default     = "genesis"
}

variable "cdn_domain_name" {
  type        = string
  description = "CDN domain name for bucket"
  default     = "storage.genesis.com"
}

variable "cdn_cert_arn" {
  type        = string
  description = "CDN cert ARN"
  default     = "aws............"
}

variable "dns_host_zone" {
  description = "The Route53 zone id"
  type        = string
}
