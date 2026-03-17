variable "common" {
  type = object({
    region     = string
    project_id = string
    project    = string
    env        = string
  })
}

variable "cluster_name" {

}


variable "vpc_network_self_link" {
  type = string
}

variable "subnetwork_self_link" {
  type = string
}

variable "node_pools" {

}
