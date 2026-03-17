# ========== VPC Configuration ==========
variable "vpc_name" {
  description = "Name for the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "azs" {
  description = "Availability zones"
  type        = list(string)
}

variable "public_subnets" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
}

# ========== ECR Configuration ==========
variable "repository_name" {
  description = "ECR repository names"
  type        = string
}


# ===== SECRET MANAGER ========
variable "secrets_manager_name" {
  description = "Secrets manager name for backend API"
  type        = string
}

variable "recovery_window_in_days" {
  description = "Number of days that AWS Secrets Manager waits before it can delete the secret. This value can be `0` to force deletion without recovery or range from `7` to `30` days. The default value is `30`"
  type        = number
}

variable "secrets_manager_fe_name" {
  description = "Secrets manager name frontend"
  type        = string
}

variable "secrets_manager_github_name" {
  description = "Secrets manager name github token"
  type        = string
}


#====== S3 STATIC WEB HOSTING =======
variable "s3_bucket_name" {
  description = "S3 bucket name for static web hosting"
  type        = string
}

#== ROUTE53 ===
variable "route53_domain_name" {
  description = "Domain name to use as Route53 zone"
  type        = string
}

variable "route53_record_name" {
  description = "Route53 record name for CloudFront distribution"
  type        = string
}

#==== ACM ====
variable "domain_name" {
  description = "Domain name to use as Route53 zone and ACM certificate"
  type        = string
}

variable "subject_alternative_names" {
  description = "Subject alternative names for ACM certificate"
  type        = list(string)
}

#== CLOUDFRONT ===
variable "cloudfront_aliases" {
  description = "List of custom domain aliases for CloudFront distribution"
  type        = list(string)
  default     = []
}


#=== GLOBAL ===
variable "name_prefix" {
  description = "Name prefix for all resources (e.g., 'datnx-lab')"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

#=== IAM ECS ===
variable "iam_allow_s3_access" {
  description = "Whether to allow ECS service to access S3 bucket"
  type        = bool
  default     = false
} 


#=== ROUTE53 ===
variable "alb_record_name" {
  description = "Name for the ALB record in Route53"
  type        = string
}

#===ALB===
variable "alb_name" {
  description = "Name for the Application Load Balancer"
  type        = string
}

variable "alb_container_port" {
  description = "Container port that ALB forwards traffic to"
  type        = number
}

variable "alb_health_check_path" {
  description = "Health check path for ALB target group"
  type        = string
}

#===ECS===
variable "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  type        = string
}

variable "ecs_service_name" {
  description = "Name of the ECS service"
  type        = string
}

variable "ecs_task_cpu" {
  description = "Task CPU units (256, 512, 1024, 2048, 4096)"
  type        = number
  default     = 256
}

variable "ecs_task_memory" {
  description = "Task memory in MiB (512, 1024, 2048, etc)"
  type        = number
  default     = 512
}

variable "ecs_desired_count" {
  description = "Number of tasks to run"
  type        = number
  default     = 2
}

variable "ecs_container_name" {
  description = "Container name in task definition"
  type        = string
}

variable "ecs_container_image" {
  description = "Docker image (ECR repository URL or Docker Hub)"
  type        = string
}

variable "ecs_container_port" {
  description = "Port the container listens on"
  type        = number
}

variable "ecs_environment_variables" {
  description = "Environment variables for the container"
  type        = map(string)
  default     = {}
}

variable "ecs_secret_keys" {
  description = "List of secret keys to fetch from Secrets Manager"
  type        = list(string)
  default     = []
}


# =============================================================================
# CI/CD CONFIGURATION
# =============================================================================
# GitHub Token Secret Name (stored in AWS Secrets Manager)
# NOTE: This should match the secrets_manager_github_name variable
# Used by CodeBuild to clone private GitHub repositories
variable "github_token_secret_name" {
  description = "AWS Secrets Manager secret name containing GitHub PAT (already created)"
  type        = string
}

# CodeBuild Configuration
variable "codebuild_image" {
  description = "Docker image for CodeBuild"
  type        = string
  default     = "aws/codebuild/standard:7.0"
}

variable "codebuild_compute_type" {
  description = "CodeBuild compute type"
  type        = string
  default     = "BUILD_GENERAL1_SMALL"
}


# Global
variable "github_organization" {
  description = "GitHub organization or username"
  type        = string
}

# Backend Pipeline
variable "backend_repo_name" {
  description = "Backend repository name"
  type        = string
}

variable "backend_branch" {
  description = "Backend branch to deploy"
  type        = string
  default     = "main"
}



# Frontend Pipeline
variable "frontend_repo_name" {
  description = "Frontend repository name"
  type        = string
}

variable "frontend_branch" {
  description = "Frontend branch to deploy"
  type        = string
  default     = "main"
}

# =============================================================================
# NOTIFICATION CONFIGURATION
# =============================================================================
variable "notification_webhook_url" {
  description = "Webhook URL for pipeline notifications (Slack, Google Chat, Discord, etc.)"
  type        = string
  default     = ""
}

variable "notification_platform" {
  description = "Notification platform type: slack, google_chat, or generic"
  type        = string
  default     = "slack"
  validation {
    condition     = contains(["slack", "google_chat", "generic"], var.notification_platform)
    error_message = "Platform must be one of: slack, google_chat, generic"
  }
}


