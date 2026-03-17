# Common variables
variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}


variable "name" {
  type        = string
}

variable "gce_type" {
  type        = string
  description = "Project name"
}

variable "subnet_zone" {
  type        = string
  description = "Project name"
}

variable "gce_os" {
  type        = string
  description = "Project name"
}

variable "vpc_network" {
  type        = string
  description = "Project name"
}

variable "vpc_subnetwork" {
  type        = string
  description = "Project name"
}

variable "gce_disk_size" {
  type = string
}

variable "allowed_cidr_blocks" {
// example
  # allowed_cidr_blocks = { 22 = ["1.1.1.1/1" , "2.2.2.2/2" ] ,
  #                         33 = ["0.3.4.5/22"]
  default = {}
}

variable "ssh_key" {}
variable "gce_disk_type" {
  default = "pd-standard"
}
variable "user_data" {
  default = ""
}