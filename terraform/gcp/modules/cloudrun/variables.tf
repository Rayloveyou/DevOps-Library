variable "common" {
  type = object({
    region     = string
    project_id = string
    project    = string
    env        = string
  })
}

variable "name" {
  type = string
}

variable "image_name" {
  type = string
}

# variable "sql_connection_name" {
#   type        = string
# }

# variable "vpc_access_connector" {
#   type        = string
# }

# variable "secret_manager_id" {
#   type        = string
# }


variable "container_port" {
}

variable "container_min_number" {
}

variable "container_max_number" {
}

variable "container_memory" {
}

variable "container_cpu" {
}
variable "command" {

}

variable "max_concurrency" {
  type = number
  default = 1000
}