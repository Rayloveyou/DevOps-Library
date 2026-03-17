variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}

variable "secret_managers" {}
# variable "secret_data" {
  
# }