#
# =============================================================================
# INFRASTRUCTURE MODULES
# =============================================================================

# VPC
module "vpc" {
  source  = "./modules/vpc"

  name = var.vpc_name
  cidr = var.vpc_cidr

  azs             = var.azs
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets

  enable_nat_gateway     = true
  single_nat_gateway     = true
  one_nat_gateway_per_az = false

  tags = var.tags
}

# ECR 
module "ecr_api" {
  source = "./modules/ecr"

  name     = var.repository_name

  tags = var.tags
}

# SECRETS MANAGER
module "secrets_manager" {
  source = "./modules/secret_manager"

  name                    = var.secrets_manager_name
  description             = "Secrets for backend API"
  recovery_window_in_days = var.recovery_window_in_days

  secret_string = jsonencode({
    MANAGED_BY = "Terraform"
  })
  ignore_secret_changes = true

  tags = var.tags
}


module "secrets_manager_frontend" {
  source = "./modules/secret_manager"

  name                    = var.secrets_manager_fe_name
  description             = "Secrets for frontend"
  recovery_window_in_days = var.recovery_window_in_days

  secret_string = jsonencode({
    MANAGED_BY = "Terraform"
  })
  ignore_secret_changes = true

  tags = var.tags
}

module "secrets_manager_github" {
  source = "./modules/secret_manager"

  name                    = var.secrets_manager_github_name
  description             = "Secrets for github token"
  recovery_window_in_days = var.recovery_window_in_days

  secret_string = jsonencode({
    MANAGED_BY = "Terraform"
  })
  ignore_secret_changes = true

  tags = var.tags
}

# S3 STATIC WEB HOSTING
module "s3_static_web" {
  source = "./modules/s3"

  bucket_name         = var.s3_bucket_name
  force_destroy       = true
  block_public_access = true
  versioning_enabled  = true

  cors_rules = [
    {
      allowed_methods = ["GET", "PUT", "POST", "HEAD"]
      allowed_origins = ["*"]
      allowed_headers = ["*"]
      expose_headers  = []
      max_age_seconds = 3000
    }
  ]

  tags = var.tags
}

# ROUTE53
data "aws_route53_zone" "this" {
  name = var.route53_domain_name
}

# ACM CERTIFICATE
module "acm" {
  source = "./modules/acm"

  domain_name               = var.domain_name
  hosted_zone_id            = data.aws_route53_zone.this.zone_id
  subject_alternative_names = var.subject_alternative_names

  providers = {
    aws = aws.us_east_1
  }
}

# =============================================================================
# CLOUDFRONT
# =============================================================================
module "cloudfront_static_web" {
  source = "./modules/cloudfront"

  comment                   = "Static web hosting - ACM validated: ${module.acm.validation_id != "" ? "Yes" : "No"}"
  aliases                   = var.cloudfront_aliases
  default_root_object       = "index.html"
  acm_certificate_arn       = module.acm.certificate_arn
  origin_id                 = "s3-origin"
  origin_bucket_domain_name = module.s3_static_web.bucket_regional_domain_name
  s3_bucket_name            = module.s3_static_web.bucket
  price_class               = "PriceClass_All"
  ipv6_enabled              = true
  enable_oac                = true

  tags = var.tags
}

# =============================================================================
# ROUTE53 RECORD FOR CLOUDFRONT
# =============================================================================
module "route53_cloudfront" {
  source = "./modules/route53"

  hosted_zone_id  = data.aws_route53_zone.this.zone_id
  record_name     = var.route53_record_name
  target_dns_name = module.cloudfront_static_web.domain_name
  target_zone_id  = module.cloudfront_static_web.hosted_zone_id

  tags = var.tags
}

module "route53_alb" {
  source = "./modules/route53"

  hosted_zone_id  = data.aws_route53_zone.this.zone_id
  record_name     = var.alb_record_name
  target_dns_name = module.alb.alb_dns_name
  target_zone_id  = module.alb.alb_zone_id
}

# =============================================================================
# IAM FOR ECS
# =============================================================================
module "iam_ecs" {
  source = "./modules/iam-ecs"

  name_prefix = var.name_prefix

  # Single secret for backend
  secret_arns = [module.secrets_manager.secret_arn]

  # S3 bucket access (optional)
  s3_bucket_arns = var.iam_allow_s3_access ? [module.s3_static_web.bucket_arn] : []
  s3_object_arns = var.iam_allow_s3_access ? ["${module.s3_static_web.bucket_arn}/*"] : []
}

# ALB
module "alb" {
  source = "./modules/alb"

  name              = var.alb_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnets
  container_port    = var.alb_container_port
  health_check_path = var.alb_health_check_path
  certificate_arn   = module.acm.certificate_arn
}

# ECS
data "aws_region" "current" {}

module "ecs" {
  source = "./modules/ecs"

  # Cluster
  cluster_name = var.ecs_cluster_name

  # Service
  name               = var.ecs_service_name
  container_name     = var.ecs_container_name
  region             = data.aws_region.current.id
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnets

  # Container
  image          = var.ecs_container_image
  container_port = var.ecs_container_port
  cpu            = var.ecs_task_cpu
  memory         = var.ecs_task_memory
  desired_count  = var.ecs_desired_count

  # IAM
  execution_role_arn = module.iam_ecs.execution_role_arn
  task_role_arn      = module.iam_ecs.task_role_arn

  # ALB
  target_group_arn = module.alb.target_group_arn
  alb_sg_id        = module.alb.alb_sg_id

  # Logs
  log_group_name     = "/ecs/${var.ecs_cluster_name}/${var.ecs_service_name}"
  log_retention_days = 30

  # Secrets Manager
  secrets_manager_name = var.secrets_manager_name

  # Env vars (non-sensitive)
  environment = [
    for key, value in var.ecs_environment_variables : {
      name  = key
      value = value
    }
  ]

  # Secrets from Secrets Manager (sensitive)
  # Format: { name = "KEY", arn = "${secret_arn}:KEY::" }
  secrets = length(var.ecs_secret_keys) > 0 ? [
    for secret_key in var.ecs_secret_keys : {
      name = secret_key
      arn  = "${module.secrets_manager.secret_arn}:${secret_key}::"
    }
  ] : []

  tags = var.tags
}



# CI/CD INFRASTRUCTURE

data "aws_caller_identity" "current" {}

module "trigger_pipeline_backend" {
  source = "./modules/trigger_pipeline"

  project    = "${var.name_prefix}-backend"  # e.g., datnx-lab-backend
  env        = var.environment
  region     = data.aws_region.current.id
  account_id = data.aws_caller_identity.current.account_id
}

module "trigger_pipeline_frontend" {
  source = "./modules/trigger_pipeline"

  project    = "${var.name_prefix}-frontend"  # e.g., datnx-lab-frontend
  env        = var.environment
  region     = data.aws_region.current.id
  account_id = data.aws_caller_identity.current.account_id
}




# PROVIDER CONFIGURATION
# GitHub token from AWS Secrets Manager
data "aws_secretsmanager_secret_version" "github_token" {
  secret_id = var.secrets_manager_github_name
}

provider "github" {
  owner = var.github_organization
  token = data.aws_secretsmanager_secret_version.github_token.secret_string
}


# BACKEND PIPELINE (ECS Deployment)
# Deploy Docker images to ECS Fargate
module "pipeline_backend" {
  source = "./modules/pipeline_ecs_be"

  # Project identification
  project = var.name_prefix
  env     = var.environment

  # CodeBuild configuration
  codebuild_image        = var.codebuild_image
  codebuild_compute_type = var.codebuild_compute_type

  # S3 and IAM from trigger_pipeline_backend
  bucketName                  = module.trigger_pipeline_backend.s3_bucket
  codepipelineRoleArn         = module.trigger_pipeline_backend.codepipeline_role_arn
  codebuildRoleArn            = module.trigger_pipeline_backend.codebuild_role_arn
  event_role_codepipeline_arn = module.trigger_pipeline_backend.event_role_codepipeline_arn

  # Git configuration
  organization = var.github_organization
  gitRepo      = var.backend_repo_name
  gitBranch    = var.backend_branch

  # ECS deployment targets
  ClusterName = module.ecs.cluster_name
  serviceName = module.ecs.service_name
  ecs_services = {
    "${var.backend_repo_name}" = {
      cluster = module.ecs.cluster_name
      service = module.ecs.service_name
    }
  }

  # GitHub webhook configuration
  github_webhook  = true
  lambda_endpoint = module.trigger_pipeline_backend.lambda_endpoint
  lambda_secret   = module.trigger_pipeline_backend.secret_key

  # Buildspec configuration
  # Using local template file (inline buildspec) until ci/buildspec.yml is committed to code repo
  buildspec_file = "${path.module}/build_spec/be-api.tftpl"

  # Environment variables injected into CodeBuild
  # These will be available as $VARIABLE_NAME in buildspec.yml
  buildspec_variables = [
    {
      key   = "ACCOUNTID"
      value = data.aws_caller_identity.current.account_id
    },
    {
      key   = "AWS_REGION"
      value = data.aws_region.current.name
    },
    {
      key   = "ECR_REPO_NAME"
      value = module.ecr_api.repository_name
    },
    {
      key   = "CONTAINER"
      value = module.ecs.container_name
    },
    {
      key   = "GITHUB_TOKEN_SECRET_NAME"
      value = module.secrets_manager_github.secret_name
      type  = "SECRETS_MANAGER"  # This tells CodeBuild to fetch from Secrets Manager
    }
  ]

  # VPC configuration (set to false if CodeBuild doesn't need private access)
  enable_vpc_config_codebuild = false
  vpc_id                      = ""
  codebuild_subnets           = []
  codedeployRoleArn           = ""

  depends_on = [module.ecs]
}

# =============================================================================
# FRONTEND PIPELINE (S3 + CloudFront Deployment)
# Deploy static assets to S3 and invalidate CloudFront cache
# Enabled via: enable_frontend_pipeline = true
# =============================================================================
module "pipeline_frontend" {
  source = "./modules/pipeline_s3&cf_fe"

  # Project identification
  project = var.name_prefix
  env     = var.environment

  # CodeBuild configuration
  codebuild_image        = var.codebuild_image
  codebuild_compute_type = var.codebuild_compute_type

  # S3 and IAM from trigger_pipeline_frontend
  bucketName                  = module.trigger_pipeline_frontend.s3_bucket
  codepipelineRoleArn         = module.trigger_pipeline_frontend.codepipeline_role_arn
  codebuildRoleArn            = module.trigger_pipeline_frontend.codebuild_role_arn
  event_role_codepipeline_arn = module.trigger_pipeline_frontend.event_role_codepipeline_arn

  # Git configuration
  organization = var.github_organization
  gitRepo      = var.frontend_repo_name
  gitBranch    = var.frontend_branch

  # GitHub webhook configuration
  github_webhook  = true
  lambda_endpoint = module.trigger_pipeline_frontend.lambda_endpoint
  lambda_secret   = module.trigger_pipeline_frontend.secret_key

  # Buildspec configuration
  buildspec_file = "${path.module}/build_spec/fe-spa.tftpl"
  buildspec_variables = [
    {
      key   = "S3_BUCKET"
      value = module.s3_static_web.bucket
    },
    {
      key   = "CLOUDFRONT_DISTRIBUTION_ID"
      value = module.cloudfront_static_web.distribution_id
    },
    {
      key   = "GITHUB_TOKEN_SECRET_NAME"
      value = module.secrets_manager_github.secret_name
      type  = "SECRETS_MANAGER"
    },
    {
      key   = "ENV_SECRET_NAME"
      value = module.secrets_manager_frontend.secret_name
    },
    {
      key   = "AWS_REGION"
      value = data.aws_region.current.name
    }
  ]

  codedeployRoleArn = ""
}

# =============================================================================
# NOTIFICATION MODULE (Slack/Google Chat)
# =============================================================================
module "notify" {
  source = "./modules/notify"

  project                 = "Datnx-Labs"
  env                     = var.environment
  destination_webhook_url = var.notification_webhook_url
  notification_platform   = var.notification_platform

  # Collect all pipeline ARNs (flexible for multiple BE/FE pipelines)
  codepipeline_arns = concat(
    [module.pipeline_backend.codepipeline_arn],
    [module.pipeline_frontend.codepipeline_arn]
  )

  depends_on = [module.pipeline_backend, module.pipeline_frontend]
}
