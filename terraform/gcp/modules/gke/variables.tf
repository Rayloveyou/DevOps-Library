variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}
# variable "node_count_on_demand" {
#   type = number
# }

variable "eso_namespace" {
  
}
variable "eso_ksa_name" {
  
}
# variable "node_type_on_demand" {
#   type = string
# }

# variable "node_count_spot" {
#   type = number
# }

# variable "node_type_spot" {
#   type = string
# }

# variable "project" {
#   type = string
# }

# variable "region" {
#   type = string
# }

variable "vpc_network_self_link" {
  type = string
}

variable "subnetwork_self_link" {
  type = string
}

variable "location" {
  type = string
}

# variable "product" {
#   type = object({
#     name = string
#     env  = string
#   })
# }

variable "node_locations" {
  
}

# variable "node_count_kafka" {
#   type = number
# }
