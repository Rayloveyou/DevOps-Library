variable "name" {
  description = "Name of the Cloud Armor policy"
  type        = string
}

variable "priority" {
  description = "Priority of the allow rule"
  type        = number
}

variable "src_ip_ranges" {
  description = "List of source IPs to allow"
  type        = list(string)
}
