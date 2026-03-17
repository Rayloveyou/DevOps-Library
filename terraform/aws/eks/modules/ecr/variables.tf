variable "name" {
  type        = string
  description = "Tên của repository ECR"
}

variable "tags" {
  type        = map(string)
  description = "Thẻ cho repository ECR"
  default     = {}
}
