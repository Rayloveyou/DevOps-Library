variable "comment" {
  type    = string
  default = null
}

variable "aliases" {
  type    = list(string)
  default = []
}

variable "acm_certificate_arn" {
  type = string
}

variable "default_root_object" {
  type    = string
  default = "index.html"
}

variable "origin_id" {
  type = string
}

variable "origin_bucket_domain_name" {
  type = string
}

variable "s3_bucket_name" {
  type = string
}

variable "price_class" {
  type    = string
  default = "PriceClass_100"
}

variable "ipv6_enabled" {
  type    = bool
  default = true
}

variable "enable_oac" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}