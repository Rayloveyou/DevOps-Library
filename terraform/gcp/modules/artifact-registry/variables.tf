variable "common" {
  type = object({
    region  = string
    project_id = string
    project = string
    env     = string
  })
}

variable "container_repo" {
  type        = set(string)
}