variable "project" {
  description = "The project name"
  type        = string
}

variable "name" {
  description = "Bucket name suffix"
  type        = string
}

variable "cors_allowed_origins" {
  type        = list(string)
  description = "Allowed origins for CORS"
  default     = ["*"]
}
