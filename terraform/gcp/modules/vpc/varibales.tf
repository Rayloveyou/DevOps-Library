# Common variables
variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}

variable "ip_cidr_range_public" {
  
}

variable "ip_cidr_range_private" {
  
}

variable "global_address_name" {
  
}