
variable "name" {
  type = string
}

variable "database_version" {
  type =  object({
    mysql-version = string
    postgres-version = string
  })
}

variable "tier" {
  type = string
}

variable "deletion_protection" {
  type = bool
}

variable "common" {
  type = object({
    region     = string
    project_id = string
    project    = string
    env        = string
  })
}

variable "vpc_network_id" {
  type = string
}

variable "self_link" {
  type = string
}

variable "private_vpc_connection" {

}

variable "disk_size" {
  type = number
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type = string
}