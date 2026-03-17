variable "project" {
  description = "Project name"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the RDS subnet group"
  type        = list(string)
}

variable "vpc_id" {
  description = "The VPC ID where the RDS instance will be deployed"
  type        = string
}

variable "rds_admin_user" {
  description = "The master username for the RDS instance"
  type        = string
}

variable "rds_admin_pw" {
  description = "The master password for the RDS instance"
  type        = string
  sensitive   = true
}

variable "public_sg_id" {
  description = "The security group ID for public access"
  type        = string
}

variable "private_sg_id" {
  description = "The security group ID for private access"
  type        = string
}

variable "eks_security_group_ids" {
  description = "List of EKS security group IDs that need access to RDS"
  type        = list(string)
  default     = []
}