variable "project" {
  description = "The project name"
  type        = string
  default     = "Genesis"
}

variable "aws_region" {
  description = "The AWS region where the resources will be created"
  type        = string
  default     = "us-east-1"
}

variable "root_domain" {
  description = "The domains for the Cloudfront distribution"
  type        = string
  default     = "example.com"
}


variable "dns_host_zone" {
  description = "The Route53 zone id"
  type        = string
}