# =============================================================================
# DEVELOP ENVIRONMENT OUTPUTS
# =============================================================================

# =============================================================================
# NETWORKING OUTPUTS
# =============================================================================

# Main VPC Outputs
output "main_vpc_id" {
  description = "ID of the main VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets (for ALB)"
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets (for ECS)"
  value       = module.networking.private_subnet_ids
}


# =============================================================================
# BACKEND INFRASTRUCTURE OUTPUTS
# # =============================================================================

# ECR Outputs
output "ecr_repository_url" {
  description = "URL of the ECR repository for backend images"
  value       = module.ecr.repository_url
}

output "ecr_repository_name" {
  description = "Name of the ECR repository"
  value       = module.ecr.repository_name
}

# ECS Outputs
output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = module.ecs.service_name
}

output "ecs_task_definition_arn" {
  description = "ARN of the ECS task definition"
  value       = module.ecs.task_definition_arn
}

output "ecs_service_sg_id" {
  description = "ID of the ECS service security group"
  value       = module.ecs.service_sg_id
}

# IAM ECS Outputs
output "ecs_execution_role_arn" {
  description = "ARN of the ECS execution role"
  value       = module.iam_ecs.execution_role_arn
}

output "ecs_task_role_arn" {
  description = "ARN of the ECS task role"
  value       = module.iam_ecs.task_role_arn
}

# ALB Outputs
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = module.alb.alb_zone_id
}

output "alb_sg_id" {
  description = "ID of the ALB security group"
  value       = module.alb.alb_sg_id
}

output "alb_target_group_arn" {
  description = "ARN of the ALB target group"
  value       = module.alb.target_group_arn
}

output "alb_https_listener_arn" {
  description = "ARN of the ALB HTTPS listener"
  value       = module.alb.https_listener_arn
}

# =============================================================================
# FRONTEND INFRASTRUCTURE OUTPUTS
# =============================================================================

# ACM Outputs
output "acm_certificate_arn" {
  description = "ARN of the API ACM certificate"
  value       = module.acm_api.certificate_arn
}

output "acm_certificate_ui_arn" {
  description = "ARN of the UI ACM certificate"
  value       = module.acm_ui.certificate_arn
}

output "acm_certificate_ui_admin_arn" {
  description = "ARN of the Admin UI ACM certificate"
  value       = module.acm_admin_ui.certificate_arn
}

# Route53 Outputs
output "api_record_fqdn" {
  description = "FQDN of the API record (api.horoyoi-game.com)"
  value       = module.route53_api.fqdn
}

output "ui_record_fqdn" {
  description = "FQDN of the UI record (ui.horoyoi-game.com)"
  value       = module.route53_ui.fqdn
}

output "ui_admin_record_fqdn" {
  description = "FQDN of the Admin UI record (dev.admin.horoyoi-game.com)"
  value       = module.route53_ui_admin.fqdn
}

# S3 Outputs
output "s3_ui_bucket_id" {
  description = "ID of the UI S3 bucket"
  value       = module.s3_ui.bucket_id
}

output "s3_ui_bucket_arn" {
  description = "ARN of the UI S3 bucket"
  value       = module.s3_ui.bucket_arn
}

output "s3_ui_bucket_name" {
  description = "Name of the UI S3 bucket"
  value       = module.s3_ui.bucket
}

output "s3_ui_bucket_regional_domain_name" {
  description = "Regional domain name of the UI S3 bucket"
  value       = module.s3_ui.bucket_regional_domain_name
}

output "s3_ui_admin_bucket_id" {
  description = "ID of the Admin UI S3 bucket"
  value       = module.s3_ui_admin.bucket_id
}

output "s3_ui_admin_bucket_arn" {
  description = "ARN of the Admin UI S3 bucket"
  value       = module.s3_ui_admin.bucket_arn
}

output "s3_ui_admin_bucket_name" {
  description = "Name of the Admin UI S3 bucket"
  value       = module.s3_ui_admin.bucket
}

output "s3_ui_admin_bucket_regional_domain_name" {
  description = "Regional domain name of the Admin UI S3 bucket"
  value       = module.s3_ui_admin.bucket_regional_domain_name
}

# CloudFront Outputs
output "cloudfront_ui_domain_name" {
  description = "Domain name of the CloudFront distribution"
  value       = module.cloudfront_ui.domain_name
}

output "cloudfront_ui_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = module.cloudfront_ui.distribution_id
}

output "cloudfront_ui_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  value       = module.cloudfront_ui.distribution_arn
}

output "cloudfront_ui_hosted_zone_id" {
  description = "Hosted zone ID of the CloudFront distribution"
  value       = module.cloudfront_ui.hosted_zone_id
}

output "cloudfront_ui_admin_domain_name" {
  description = "Domain name of the Admin UI CloudFront distribution"
  value       = module.cloudfront_ui_admin.domain_name
}

output "cloudfront_ui_admin_distribution_id" {
  description = "ID of the Admin UI CloudFront distribution"
  value       = module.cloudfront_ui_admin.distribution_id
}

output "cloudfront_ui_admin_distribution_arn" {
  description = "ARN of the Admin UI CloudFront distribution"
  value       = module.cloudfront_ui_admin.distribution_arn
}

output "cloudfront_ui_admin_hosted_zone_id" {
  description = "Hosted zone ID of the Admin UI CloudFront distribution"
  value       = module.cloudfront_ui_admin.hosted_zone_id
}


# =============================================================================
# SECURITY OUTPUTS
# =============================================================================

# Secrets Manager Outputs
output "app_secret_name" {
  description = "Name of the application secret"
  value       = module.secrets_manager.secret_name
}

output "app_secret_arn" {
  description = "ARN of the application secret"
  value       = module.secrets_manager.secret_arn
}

output "github_token_secret_name" {
  description = "Name of the GitHub access token secret"
  value       = module.github_token_secret.secret_name
}

output "app_secret_fe_admin_name" {
  description = "Name of the Admin frontend secret"
  value       = module.secrets_manager_fe_admin.secret_name
}

output "app_secret_fe_admin_arn" {
  description = "ARN of the Admin frontend secret"
  value       = module.secrets_manager_fe_admin.secret_arn
}

output "github_token_secret_arn" {
  description = "ARN of the GitHub access token secret"
  value       = module.github_token_secret.secret_arn
}

# =============================================================================
# CI/CD PIPELINE OUTPUTS
# =============================================================================

# Trigger Pipeline Outputs (Backend)
output "trigger_pipeline_s3_bucket" {
  description = "S3 bucket name for backend pipeline artifacts"
  value       = module.trigger_pipeline.s3_bucket
}

output "trigger_pipeline_codebuild_role_arn" {
  description = "CodeBuild role ARN for backend pipeline"
  value       = module.trigger_pipeline.codebuild_role_arn
}

output "trigger_pipeline_codepipeline_role_arn" {
  description = "CodePipeline role ARN for backend pipeline"
  value       = module.trigger_pipeline.codepipeline_role_arn
}

output "trigger_pipeline_lambda_endpoint" {
  description = "Lambda endpoint URL for backend GitHub webhook processing"
  value       = module.trigger_pipeline.lambda_endpoint
}

output "trigger_pipeline_secret_key" {
  description = "Secret key for backend webhook validation"
  value       = module.trigger_pipeline.secret_key
  sensitive   = true
}

output "trigger_pipeline_event_role_arn" {
  description = "EventBridge role ARN for backend pipeline"
  value       = module.trigger_pipeline.event_role_codepipeline_arn
}

# Trigger Pipeline Outputs (Frontend)
output "trigger_pipeline_fe_s3_bucket" {
  description = "S3 bucket names for frontend pipelines"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.s3_bucket }
}

output "trigger_pipeline_fe_codebuild_role_arn" {
  description = "CodeBuild role ARNs for frontend pipelines"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.codebuild_role_arn }
}

output "trigger_pipeline_fe_codepipeline_role_arn" {
  description = "CodePipeline role ARNs for frontend pipelines"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.codepipeline_role_arn }
}

output "trigger_pipeline_fe_lambda_endpoint" {
  description = "Lambda endpoints for frontend GitHub webhook processing"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.lambda_endpoint }
}

output "trigger_pipeline_fe_secret_key" {
  description = "Secret keys for frontend webhook validation"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.secret_key }
  sensitive   = true
}

output "trigger_pipeline_fe_event_role_arn" {
  description = "EventBridge role ARNs for frontend pipelines"
  value       = { for k, v in module.trigger_pipeline_fe : k => v.event_role_codepipeline_arn }
}

# Backend Pipeline Outputs (CodeBuild Security Groups)
output "codebuild_be_sg_ids" {
  description = "Security Group IDs of the backend CodeBuild projects"
  value       = { for k, v in module.codepipeline_be : k => v.codebuild_sg_id }
}

# =============================================================================
# BASTION HOST OUTPUTS
# =============================================================================

output "bastion_instance_id" {
  description = "EC2 instance ID of the bastion host"
  value       = module.bastion.instance_id
}

output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = module.bastion.elastic_ip
}

output "bastion_ssh_command" {
  description = "SSH command to connect to bastion host"
  value       = module.bastion.ssh_command
}

output "bastion_ssm_command" {
  description = "AWS SSM Session Manager command"
  value       = module.bastion.ssm_session_command
}

# =============================================================================
# SES OUTPUTS
# =============================================================================
output "ses_domain_identity_arn" {
  description = "SES domain identity ARN for dev.horoyoi-game.com"
  value       = module.ses.domain_identity_arn
}

output "ses_dkim_records" {
  description = "DKIM records to publish (created via Route53)"
  value       = module.ses.dkim_records
}

output "ses_mail_from_domain" {
  description = "MAIL FROM domain"
  value       = module.ses.mail_from_domain
}
