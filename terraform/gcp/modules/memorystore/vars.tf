variable "common" {
  type = object({
    region     = string
    project_id = string
    project    = string
    env        = string
  })
}

variable "name" {}
variable "tier" {
  default = "BASIC"
}
variable "memory_size_gb" {}
variable "redis_version" {}
variable "connect_mode" {
  default = "DIRECT_PEERING"
}
variable "authorized_network" {}
variable "vpc_network" {
  
}
