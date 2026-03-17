# =============================================================================
# ECS MODULE VARIABLES
# =============================================================================

variable "name" {
  description = "Name của ECS service"
  type        = string
}

variable "container_name" {
  description = "Name của container trong task definition"
  type        = string
  default     = ""  # If empty, use service name
}

variable "vpc_id" {
  description = "ID của VPC để tạo security group"
  type        = string
}



variable "image" {
  description = "Docker image URI cho container"
  type        = string
}

variable "container_port" {
  description = "Port mà container expose"
  type        = number
  default     = 80
}

variable "cpu" {
  description = "CPU units cho task definition (256, 512, 1024, 2048, 4096)"
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory (MB) cho task definition"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Số lượng tasks mong muốn"
  type        = number
  default     = 1
}

variable "target_group_arn" {
  description = "ARN của ALB target group"
  type        = string
}

variable "execution_role_arn" {
  description = "ARN của IAM role cho ECS task execution"
  type        = string
}

variable "task_role_arn" {
  description = "ARN của IAM role cho ECS task"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "environment" {
  description = "List environment variables cho container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "secrets" {
  description = "List secrets từ AWS Secrets Manager"
  type = list(object({
    name = string
    arn  = string
  }))
  default = []
}

variable "additional_security_group_ids" {
  description = "List IDs của additional security groups cho ECS service"
  type        = list(string)
  default     = []
}

variable "tags" {
    description = "Common tags to be applied to resources"
    type        = map(string)
    default = {} 
}

variable "secrets_manager_name" {
  description = "Tên của Secrets Manager secret chứa environment variables"
  type        = string
}


variable "cluster_name" {
  description = "Tên của ECS cluster"
  type        = string
}

variable "log_group_name" {
  description = "Tên của CloudWatch log group"
  type        = string
}

variable "log_retention_days" {
  description = "Số ngày giữ logs trong CloudWatch"
  type        = number
  default     = 30
}

variable "alb_sg_id" {
  description = "Security Group ID của ALB"
  type        = string
}

variable "private_subnet_ids" {
  description = "List IDs của private subnets cho ECS service"
  type        = list(string)
}

variable "force_new_deployment" {
  description = "Có force deployment mới không"
  type        = bool
  default     = false
}