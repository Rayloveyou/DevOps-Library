# ========== VPC Configuration ==========
vpc_name        = "<your-vpc-name>"
vpc_cidr        = "10.0.0.0/16"
azs             = ["<region>a", "<region>b"]
public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnets = ["10.0.16.0/24", "10.0.17.0/24"]

tags = {
  Terraform   = "true"
  Environment = "<env>"
  Project     = "<project-name>"
}

# ======== ECR====
repository_name = "<your-ecr-repo-name>"

# ==== SECRET MANAGER ====
secrets_manager_name        = "<your-secret-name>"
recovery_window_in_days     = 0
secrets_manager_fe_name     = "<your-fe-secret-name>"
secrets_manager_github_name = "<your-github-secret-name>"

#==== S3 STATIC WEB HOSTING ===
s3_bucket_name = "<your-s3-bucket-name>"

#=== ROUTE53 ====
route53_domain_name = "<your-domain.com>"
route53_record_name = "<ui-subdomain>"
alb_record_name     = "<api-subdomain>"

#==== ACM ===
domain_name = "<your-domain.com>"
subject_alternative_names = [
  "<subdomain1.your-domain.com>",
  "<subdomain2.your-domain.com>",
  "*.<your-domain.com>"
]

#==== CLOUDFRONT ===
cloudfront_aliases = ["<your-cf-alias.your-domain.com>"]

#==== IAM ECS ===
name_prefix         = "<your-project-prefix>"
iam_allow_s3_access = false  # Set true if ECS needs S3 access

#=== ALB ===
alb_name              = "<your-alb-name>"
alb_container_port    = 5001
alb_health_check_path = "/health"

#=== ECS ===
ecs_cluster_name     = "<your-cluster-name>"
ecs_service_name     = "<your-service-name>"
ecs_task_cpu         = 256   # 0.25 vCPU
ecs_task_memory      = 512   # 512 MiB
ecs_desired_count    = 1
ecs_container_name   = "<your-container-name>"
ecs_container_image  = "<account-id>.dkr.ecr.<region>.amazonaws.com/<repo-name>:latest"
ecs_container_port   = 5001  # Same as alb_container_port

ecs_environment_variables = {
  NODE_ENV    = "production"
  PORT        = "5001"
  CORS_ORIGIN = "*"
}

ecs_secret_keys = [
  "MONGODB_URI"
]

# =============================================================================
# CI/CD CONFIGURATION
# =============================================================================

# Global
environment = "<env>"  # e.g. staging, production

# GitHub Configuration
github_organization      = "<your-github-org-or-username>"
github_token_secret_name = "<your-github-secret-name>"  # Must match secrets_manager_github_name

# Backend Pipeline
backend_repo_name = "<your-backend-repo>"
backend_branch    = "<branch>"

# Frontend Pipeline
frontend_repo_name = "<your-frontend-repo>"
frontend_branch    = "<branch>"

# # CodeBuild Configuration
# codebuild_image        = "aws/codebuild/standard:7.0"
# codebuild_compute_type = "BUILD_GENERAL1_SMALL"

# =============================================================================
# NOTIFICATION CONFIGURATION
# =============================================================================
notification_webhook_url = "<your-webhook-url>"  # e.g. Google Chat / Slack webhook URL
notification_platform    = "google_chat"          # Options: slack, google_chat, generic
