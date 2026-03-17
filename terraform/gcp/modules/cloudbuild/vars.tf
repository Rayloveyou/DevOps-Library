variable "common" {
  type = object({
    region  = string
    project_id = string
    project_number = string
    project = string
    env     = string
  })
}

variable "repo_name" {
}
# variable "service_account" {
  
# }

variable "github_url" {
  
}

variable "github_branch" {
  
}

variable "github_secret_version_id" {
  
}

variable "github_secret_name" {
  
}