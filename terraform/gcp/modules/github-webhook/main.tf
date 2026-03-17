resource "github_repository_webhook" "bar" {
  repository = var.repository

  configuration {
    url          = var.github_url
    content_type = "json"
    insecure_ssl = false
    secret       = var.webhook_secret
  }

  events = ["push"]
}
variable "repository" {
}
variable "github_url" {}

variable "webhook_secret" {
  
}
