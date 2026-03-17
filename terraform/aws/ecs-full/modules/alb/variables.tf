variable "name" { type = string }
variable "vpc_id" { type = string }
variable "public_subnet_ids" {
  type = list(string)
  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "ALB requires at least two public subnets in different AZs."
  }
}
variable "certificate_arn" { type = string }
variable "container_port" { type = number }
variable "health_check_path" {
  type    = string
  default = "/health"
} # chưa dùng


# Chặn quên 2 public subnets
