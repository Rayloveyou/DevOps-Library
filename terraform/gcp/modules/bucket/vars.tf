
variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}
variable "public_bucket"{
  type = bool
  default = false
}

variable "name" {}
variable "location" {}