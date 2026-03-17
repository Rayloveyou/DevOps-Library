variable "name_prefix" { type = string }
variable "secret_arns" { 
    type = list(string) 
    default = [] 
}

variable "s3_bucket_arns" {
  description = "List of S3 bucket ARNs for bucket-level permissions (e.g., ListBucket)"
  type        = list(string)
  default     = []
}

variable "s3_object_arns" {
  description = "List of S3 object ARNs (e.g., bucket ARN with /*) for object-level permissions such as PutObject"
  type        = list(string)
  default     = []
}
