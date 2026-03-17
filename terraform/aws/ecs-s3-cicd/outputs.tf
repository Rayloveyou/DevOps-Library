# =============================================================================
# OUTPUTS
# =============================================================================

# =============================================================================
# VPC OUTPUTS
# =============================================================================
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnets
}

# =============================================================================
# ECR OUTPUTS
# =============================================================================
output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr_api.repository_url
}

output "ecr_repository_arn" {
  description = "ECR repository ARN"
  value       = module.ecr_api.repository_arn
}

output "ecr_repository_name" {
  description = "ECR repository name"
  value       = module.ecr_api.repository_name
}

# =============================================================================
# S3 OUTPUTS
# =============================================================================
output "s3_bucket_name" {
  description = "S3 bucket name"
  value       = module.s3_static_web.bucket
}

output "s3_bucket_arn" {
  description = "S3 bucket ARN"
  value       = module.s3_static_web.bucket_arn
}

output "s3_bucket_domain_name" {
  description = "S3 bucket regional domain name"
  value       = module.s3_static_web.bucket_regional_domain_name
}

# =============================================================================
# CLOUDFRONT OUTPUTS
# =============================================================================
output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = module.cloudfront_static_web.distribution_id
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = module.cloudfront_static_web.domain_name
}

output "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN"
  value       = module.cloudfront_static_web.distribution_arn
}

# =============================================================================
# ROUTE53 OUTPUTS
# =============================================================================
output "route53_cloudfront_record_fqdn" {
  description = "Route53 record FQDN for CloudFront"
  value       = module.route53_cloudfront.fqdn
}

output "route53_alb_record_fqdn" {
  description = "Route53 record FQDN for ALB"
  value       = module.route53_alb.fqdn
}

# =============================================================================
# ACM CERTIFICATE OUTPUTS
# =============================================================================
output "acm_certificate_arn" {
  description = "ACM certificate ARN"
  value       = module.acm.certificate_arn
}

# =============================================================================
# SECRETS MANAGER OUTPUTS
# =============================================================================
output "secrets_manager_arn" {
  description = "Secrets Manager secret ARN"
  value       = module.secrets_manager.secret_arn
}

output "secrets_manager_fe_arn" {
  description = "Secrets Manager secret ARN"
  value       = module.secrets_manager_frontend.secret_arn
}

output "secrets_manager_github_arn" {
  description = "Secrets Manager secret ARN"
  value       = module.secrets_manager_github.secret_arn
}

# =============================================================================
# IAM ECS OUTPUTS
# =============================================================================
output "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  value       = module.iam_ecs.execution_role_arn
}

output "ecs_task_role_arn" {
  description = "ECS task role ARN"
  value       = module.iam_ecs.task_role_arn
}

# =============================================================================
# ALB OUTPUTS
# =============================================================================
output "alb_dns_name" {
  description = "ALB DNS name"
  value       = module.alb.alb_dns_name
}

output "alb_arn" {
  description = "ALB ARN"
  value       = module.alb.alb_arn
}

output "alb_target_group_arn" {
  description = "ALB target group ARN"
  value       = module.alb.target_group_arn
}

# =============================================================================
# ECS OUTPUTS
# =============================================================================
output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.ecs.cluster_name
}

output "ecs_cluster_arn" {
  description = "ECS cluster ARN"
  value       = module.ecs.cluster_arn
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = module.ecs.service_name
}

# =============================================================================
# CI/CD OUTPUTS
# =============================================================================

# GitHub Configuration
output "github_organization" {
  description = "GitHub organization/username configured for CI/CD"
  value       = var.github_organization
}

output "github_backend_repository" {
  description = "Full GitHub repository path for backend"
  value       = "${var.github_organization}/${var.backend_repo_name}"
}

output "github_backend_branch" {
  description = "Backend branch being deployed"
  value       = var.backend_branch
}

# Trigger Pipeline Backend
output "backend_lambda_webhook_url" {
  description = "Lambda webhook URL for backend (configure this in GitHub)"
  value       = module.trigger_pipeline_backend.lambda_endpoint
}

output "backend_lambda_webhook_secret" {
  description = "Lambda webhook secret for backend (configure this in GitHub)"
  value       = module.trigger_pipeline_backend.secret_key
  sensitive   = true
}

output "backend_artifact_bucket" {
  description = "S3 bucket for backend pipeline artifacts"
  value       = module.trigger_pipeline_backend.s3_bucket
}

# Trigger Pipeline Frontend
output "frontend_lambda_webhook_url" {
  description = "Lambda webhook URL for frontend (configure this in GitHub)"
  value       = module.trigger_pipeline_frontend.lambda_endpoint
}

output "frontend_lambda_webhook_secret" {
  description = "Lambda webhook secret for frontend (configure this in GitHub)"
  value       = module.trigger_pipeline_frontend.secret_key
  sensitive   = true
}

output "frontend_artifact_bucket" {
  description = "S3 bucket for frontend pipeline artifacts"
  value       = module.trigger_pipeline_frontend.s3_bucket
}

# CI/CD Summary
output "cicd_summary" {
  description = "CI/CD configuration summary"
  value = {
    github_org           = var.github_organization
    backend_repo         = var.backend_repo_name
    backend_branch       = var.backend_branch
    backend_webhook_url  = module.trigger_pipeline_backend.lambda_endpoint
    frontend_webhook_url = module.trigger_pipeline_frontend.lambda_endpoint
  }
}
