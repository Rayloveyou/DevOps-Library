# =============================================================================
# DEVELOP ENVIRONMENT - IZAKAYA HOROYOI GAME INFRASTRUCTURE
# =============================================================================

# =============================================================================
# DATA SOURCES
# =============================================================================
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Route53 hosted zone cho domain horoyoi-game.com
data "aws_route53_zone" "devops" {
  name = "horoyoi-game.com"
  # name = "izakaya.sotatek.works"
}


# =============================================================================
# NETWORKING MODULE (Main VPC with Peering)
# =============================================================================
module "networking" {
  source = "../../modules/networking"

  # VPC Configuration
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["ap-southeast-1a", "ap-southeast-1b"] # Singapore AZs

  # ALB cần >= 2 public subnets (2 AZ)
  public_subnet_cidrs = ["10.0.1.0/24", "10.0.11.0/24"]

  # Dev: 1 private subnet (AZ-a). Sau này prod thêm "10.0.12.0/24"
  private_subnet_cidrs = ["10.0.2.0/24"]

  # NAT ở AZ index 0 (ap-southeast-1a)
  nat_az_index = 0


  # MongoDB Atlas VPC Peering (Optional)
  mongodb_atlas_peering_connection_id = "pcx-08a735331888f232f" # Điền ID thực tế hoặc để trống ""
  mongodb_atlas_cidr                  = "192.168.248.0/21"      # CIDR của MongoDB Atlas

  # Tags
  project_name = "izakaya"
  environment  = "develop"
  common_tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# =============================================================================
# MONGODB ATLAS VPC PEERING (Manual Setup - Atlas Initiated)
# =============================================================================
# Cách đơn giản:
# 1. MongoDB Atlas Dashboard → Network Access → Peering
# 2. Tạo peering connection với thông tin AWS VPC
# 3. AWS Console → VPC → Peering Connections → Accept request

# =============================================================================
# ECR MODULE (Container Registry)
# =============================================================================
module "ecr" {
  source = "../../modules/ecr"

  name = "izakaya-backend-develop"

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# =============================================================================
# SECRETS MANAGER
# =============================================================================
module "secrets_manager" {
  source = "../../modules/secrets-manager"

  name        = "izakaya-develop-backend-secret"
  description = "Application secrets for Izakaya backend"

  # Để trống để test (sau này sẽ thêm secrets khi cần)
  secret_string_map = {}

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}


module "secrets_manager_fe" {
  source = "../../modules/secrets-manager"

  name        = "izakaya-develop-fe-secret"
  description = "Application secrets for Izakaya frontend"

  # Để trống để test (sau này sẽ thêm secrets khi cần)
  secret_string_map = {}

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

module "secrets_manager_fe_admin" {
  source = "../../modules/secrets-manager"

  name        = "izakaya-develop-fe-admin-secret"
  description = "Application secrets for Izakaya admin frontend"

  secret_string_map = {}

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# =============================================================================
# S3 BUCKETS
# =============================================================================

# S3 bucket để lưu trữ hình ảnh do backend upload
module "s3_image" {
  source = "../../modules/s3"

  # S3 bucket names must be lowercase
  bucket_name         = "develop-izakayaimage"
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

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# =============================================================================
# GITHUB ACCESS TOKEN SECRET
# =============================================================================
module "github_token_secret" {
  source = "../../modules/secrets-manager"

  name        = "izakaya-develop-github-token"
  description = "GitHub access token for CI/CD pipelines"

  # Để trống để bạn tự thêm token sau
  secret_string_map = {}

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
    Purpose     = "CI/CD"
    Service     = "GitHub"
  }
}

# =============================================================================
# IAM ECS ROLES
# =============================================================================
module "iam_ecs" {
  source         = "../../modules/iam-ecs"
  name_prefix    = "izakaya-develop-be"
  secret_arns    = [module.secrets_manager.secret_arn]
  s3_bucket_arns = [module.s3_image.bucket_arn]
  s3_object_arns = ["${module.s3_image.bucket_arn}/*"]
}

# =============================================================================
# ACM CERTIFICATES
# =============================================================================

# SSL Certificate cho API domain
module "acm_api" {
  source = "../../modules/acm"

  domain_name = "api.dev.horoyoi-game.com"
  # domain_name    = "dev.api.izakaya.sotatek.works"
  hosted_zone_id = data.aws_route53_zone.devops.zone_id
}

# SSL Certificate cho UI domain (CloudFront yêu cầu ở us-east-1)
module "acm_ui" {
  source = "../../modules/acm"

  domain_name = "dev.horoyoi-game.com"
  # domain_name    = "dev.izakaya.sotatek.works"
  hosted_zone_id = data.aws_route53_zone.devops.zone_id

  providers = {
    aws = aws.us_east_1
  }
}

# SSL Certificate cho Admin UI domain (CloudFront yêu cầu ở us-east-1)
module "acm_admin_ui" {
  source = "../../modules/acm"

  domain_name    = "dev.admin.horoyoi-game.com"
  hosted_zone_id = data.aws_route53_zone.devops.zone_id

  providers = {
    aws = aws.us_east_1
  }
}

# =============================================================================
# ALB MODULE (Application Load Balancer)
# =============================================================================
module "alb" {
  source = "../../modules/alb"

  name              = "izakaya-develop-be"
  vpc_id            = module.networking.vpc_id
  public_subnet_ids = module.networking.public_subnet_ids
  container_port    = 3003
  health_check_path = "/api/health"
  certificate_arn   = module.acm_api.certificate_arn
}

# =============================================================================
# ECS MODULE (Backend Service)
# =============================================================================
module "ecs" {
  source = "../../modules/ecs"

  # Basic Configuration
  name           = "izakaya-develop-backend"
  region         = data.aws_region.current.name
  cluster_name   = "izakaya-develop-backend-cluster"
  log_group_name = "/ecs/izakaya-develop-be"

  # VPC Configuration
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids

  # ALB Configuration
  alb_sg_id        = module.alb.alb_sg_id
  target_group_arn = module.alb.target_group_arn

  # IAM Roles
  execution_role_arn = module.iam_ecs.execution_role_arn
  task_role_arn      = module.iam_ecs.task_role_arn

  # Container Configuration
  image          = "${module.ecr.repository_url}:latest"
  container_port = 3003
  desired_count  = 1

  # Secrets Manager Configuration
  secrets_manager_name = module.secrets_manager.secret_name

  # Environment Variables (non-sensitive data)
  environment = [
    { name = "ENV_TYPE", value = "dev" },
    { name = "APP_NAME", value = "IzakayaHoroyoiGame" },
    { name = "NODE_PORT", value = "3003" },
    { name = "USER_SITE", value = "https://dev.horoyoi-game.com" },
    { name = "ADMIN_SITE", value = "https://dev.admin.horoyoi-game.com" },
    { name = "SWAGGER_PATH", value = "/docs" },
    { name = "AWS_S3_BUCKET_NAME", value = module.s3_image.bucket },
    { name = "AWS_SES_FROM_EMAIL", value = "mail.dev.horoyoi-game.com" },

  ]

  # Secrets từ Secrets Manager (sensitive data)
  secrets = [
    { name = "MONGO_USER", arn = "${module.secrets_manager.secret_arn}:MONGO_USER::" },
    { name = "MONGO_PWD", arn = "${module.secrets_manager.secret_arn}:MONGO_PWD::" },
    { name = "MONGO_DB", arn = "${module.secrets_manager.secret_arn}:MONGO_DB::" },
    { name = "MONGO_HOST", arn = "${module.secrets_manager.secret_arn}:MONGO_HOST::" },
    { name = "MONGO_PORT", arn = "${module.secrets_manager.secret_arn}:MONGO_PORT::" },
    { name = "MONGO_CLUSTER", arn = "${module.secrets_manager.secret_arn}:MONGO_CLUSTER::" },
    { name = "JWT_KEY", arn = "${module.secrets_manager.secret_arn}:JWT_KEY::" },
    { name = "TELEGRAM_BOT_TOKEN", arn = "${module.secrets_manager.secret_arn}:TELEGRAM_BOT_TOKEN::" },
    { name = "SWAGGER_PWD", arn = "${module.secrets_manager.secret_arn}:SWAGGER_PWD::" },
    { name = "SWAGGER_USER", arn = "${module.secrets_manager.secret_arn}:SWAGGER_USER::" },
    { name = "SECRET_KEY", arn = "${module.secrets_manager.secret_arn}:SECRET_KEY::" },
    { name = "ACCESS_TOKEN_EXPIRED_IN", arn = "${module.secrets_manager.secret_arn}:ACCESS_TOKEN_EXPIRED_IN::" },
    { name = "REFRESH_TOKEN_EXPIRED_IN", arn = "${module.secrets_manager.secret_arn}:REFRESH_TOKEN_EXPIRED_IN::" },
    { name = "SMTP_HOST", arn = "${module.secrets_manager.secret_arn}:SMTP_HOST::" },
    { name = "SMTP_PORT", arn = "${module.secrets_manager.secret_arn}:SMTP_PORT::" },
    { name = "SMTP_USER", arn = "${module.secrets_manager.secret_arn}:SMTP_USER::" },
    { name = "SMTP_PASS", arn = "${module.secrets_manager.secret_arn}:SMTP_PASS::" },
    { name = "AWS_REGION", arn = "${module.secrets_manager.secret_arn}:AWS_REGION::" },

  ]


  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# =============================================================================
# ROUTE53 RECORDS
# =============================================================================

# DNS record cho API domain
module "route53_api" {
  source = "../../modules/route53"

  hosted_zone_id = data.aws_route53_zone.devops.zone_id
  record_name    = "api.dev" # OLD
  # record_name     = "dev.api"  # NEW
  target_dns_name = module.alb.alb_dns_name
  target_zone_id  = module.alb.alb_zone_id

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# DNS record cho UI domain (alias đến CloudFront)
module "route53_ui" {
  source = "../../modules/route53"

  hosted_zone_id  = data.aws_route53_zone.devops.zone_id
  record_name     = "dev"
  target_dns_name = module.cloudfront_ui.domain_name    # CloudFront domain name
  target_zone_id  = module.cloudfront_ui.hosted_zone_id # CloudFront hosted zone ID

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

module "route53_ui_admin" {
  source = "../../modules/route53"

  hosted_zone_id  = data.aws_route53_zone.devops.zone_id
  record_name     = "dev.admin"
  target_dns_name = module.cloudfront_ui_admin.domain_name
  target_zone_id  = module.cloudfront_ui_admin.hosted_zone_id

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# DMARC record for SES (recommendation)
resource "aws_route53_record" "dmarc_dev" {
  zone_id = data.aws_route53_zone.devops.zone_id
  name    = "_dmarc.dev.horoyoi-game.com"
  type    = "TXT"
  ttl     = 300
  records = [
    "v=DMARC1; p=quarantine; rua=mailto:dmarc-reports@dev.horoyoi-game.com; ruf=mailto:dmarc-reports@dev.horoyoi-game.com; fo=1"
  ]
}

# =============================================================================
# FRONTEND INFRASTRUCTURE (S3 + CloudFront + Route53)
# =============================================================================

# S3 bucket để host frontend assets (private, truy cập qua CloudFront OAC)
module "s3_ui" {
  source = "../../modules/s3"

  bucket_name         = "develop-izakaya-horoyoi-game-fe"
  force_destroy       = true
  block_public_access = true
  versioning_enabled  = true

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# S3 bucket để host admin frontend assets
module "s3_ui_admin" {
  source = "../../modules/s3"

  bucket_name         = "develop-izakaya-horoyoi-game-fe-admin"
  force_destroy       = true
  block_public_access = true
  versioning_enabled  = true

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# CloudFront distribution cho frontend
module "cloudfront_ui" {
  source = "../../modules/cloudfront"

  comment = "izakaya UI - develop"
  aliases = ["dev.horoyoi-game.com"]
  # aliases             = ["dev.izakaya.sotatek.works"]

  acm_certificate_arn = module.acm_ui.certificate_arn
  default_root_object = "index.html"

  origin_id                 = "s3-ui-origin"
  origin_bucket_domain_name = module.s3_ui.bucket_regional_domain_name
  s3_bucket_name            = module.s3_ui.bucket

  price_class  = "PriceClass_All" #Use all edge locations (best performance)  
  ipv6_enabled = true
  enable_oac   = true

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}

# CloudFront distribution cho admin frontend
module "cloudfront_ui_admin" {
  source = "../../modules/cloudfront"

  comment = "izakaya Admin UI - develop"
  aliases = ["dev.admin.horoyoi-game.com"]

  acm_certificate_arn = module.acm_admin_ui.certificate_arn
  default_root_object = "index.html"

  origin_id                 = "s3-ui-admin-origin"
  origin_bucket_domain_name = module.s3_ui_admin.bucket_regional_domain_name
  s3_bucket_name            = module.s3_ui_admin.bucket

  price_class  = "PriceClass_All"
  ipv6_enabled = true
  enable_oac   = true

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}


# =============================================================================
# CI/CD PIPELINES
# =============================================================================


# =============================================================================
# TRIGGER PIPELINE MODULE (GitHub Webhook + Lambda + S3)
# =============================================================================
module "trigger_pipeline" {
  source = "../../modules/trigger_pipeline"

  project    = "izakaya-horoyoi-game-be"
  env        = "develop"
  region     = data.aws_region.current.name
  account_id = data.aws_caller_identity.current.account_id

}


locals {
  fe_repos = {
    "izakaya-horoyoi-game-fe" = {
      branch    = "develop"
      org       = "sotatek-dev"
      distro_id = module.cloudfront_ui.distribution_id
      secret    = module.secrets_manager_fe.secret_name
    }
    "izakaya-horoyoi-game-fe-admin" = {
      branch       = "develop"
      org          = "sotatek-dev"
      distro_id    = module.cloudfront_ui_admin.distribution_id
      secret       = module.secrets_manager_fe_admin.secret_name
      project_slug = "izhg-fe-admin" // Đặt slug để tránh tên bị dài gây lỗi
    }
  }
}

module "trigger_pipeline_fe" {
  for_each = local.fe_repos
  source   = "../../modules/trigger_pipeline"

  project    = coalesce(try(each.value.project_slug, null), each.key)
  env        = "develop"
  region     = data.aws_region.current.name
  account_id = data.aws_caller_identity.current.account_id
}


# =============================================================================
# BACKEND PIPELINE MODULE (ECS Deployment)
# =============================================================================
module "codepipeline_be" {
  for_each = { for github in local.github_repos_be : github["name_repo"] => github }
  source   = "../../modules/pipeline_ecs_be"

  project                = "izakaya"
  env                    = "develop"
  codebuild_image        = "aws/codebuild/standard:6.0"
  codebuild_compute_type = "BUILD_GENERAL1_SMALL"

  # S3 bucket từ trigger_pipeline module
  bucketName          = module.trigger_pipeline.s3_bucket
  codepipelineRoleArn = module.trigger_pipeline.codepipeline_role_arn

  # Git configuration
  gitBranch    = each.value.branch
  gitRepo      = each.value.name_repo
  organization = each.value.organization

  # ECS configuration - sử dụng module names đúng
  ClusterName  = module.ecs.cluster_name
  serviceName  = module.ecs.service_name
  ecs_services = [module.ecs.task_definition_arn] # Phải là list để for_each hoạt động

  # IAM roles từ trigger_pipeline
  codebuildRoleArn            = module.trigger_pipeline.codebuild_role_arn
  codedeployRoleArn           = ""
  event_role_codepipeline_arn = module.trigger_pipeline.event_role_codepipeline_arn

  # Lambda configuration
  lambda_endpoint = module.trigger_pipeline.lambda_endpoint
  lambda_secret   = module.trigger_pipeline.secret_key

  # Build configuration
  buildspec_file      = "./build_spec/be-api.tftpl"
  buildspec_variables = each.value.buildspec_variables
  github_webhook      = true

  # VPC configuration - sử dụng module names đúng
  enable_vpc_config_codebuild = true
  vpc_id                      = module.networking.vpc_id
  codebuild_subnets           = module.networking.private_subnet_ids

  depends_on = [module.ecs]
}
locals {
  github_repos_be = [
    {
      name_repo    = "izakaya-horoyoi-game-be",
      branch       = "develop",
      organization = "sotatek-dev",
      buildspec_variables = [
        {
          key   = "PROJECT"
          value = "izakaya-horoyoi-game-be"
        },
        {
          key   = "ENV"
          value = "develop"
        },
        {
          key   = "ACCOUNTID"
          value = data.aws_caller_identity.current.account_id
        },
        {
          key   = "AWS_REGION"
          value = data.aws_region.current.name
        },
        {
          key   = "ENV_SECRET_NAME"
          value = module.secrets_manager.secret_name
        },
        {
          key   = "ECR_REPO_NAME"
          value = module.ecr.repository_name
        },
        {
          key   = "GITHUB_TOKEN_SECRET_NAME"
          value = module.github_token_secret.secret_name
        },
        {
          key   = "CONTAINER"
          value = module.ecs.container_name
        }
      ]
    },
  ]
}


module "codepipeline-fe" {
  for_each = local.fe_repos

  source = "../../modules/pipeline_s3&cf_fe"

  project                     = "izakaya"
  env                         = "develop"
  codebuild_image             = "aws/codebuild/standard:6.0"
  codebuild_compute_type      = "BUILD_GENERAL1_SMALL"
  bucketName                  = module.trigger_pipeline_fe[each.key].s3_bucket
  codepipelineRoleArn         = module.trigger_pipeline_fe[each.key].codepipeline_role_arn
  gitBranch                   = each.value.branch
  gitRepo                     = each.key
  organization                = each.value.org
  codebuildRoleArn            = module.trigger_pipeline_fe[each.key].codebuild_role_arn
  codedeployRoleArn           = ""
  event_role_codepipeline_arn = module.trigger_pipeline_fe[each.key].event_role_codepipeline_arn
  lambda_endpoint             = module.trigger_pipeline_fe[each.key].lambda_endpoint
  lambda_secret               = module.trigger_pipeline_fe[each.key].secret_key
  buildspec_file              = "./build_spec/fe.tftpl"
  github_webhook              = true
  buildspec_variables = [
    {
      key   = "PROJECT"
      value = each.key
    },
    {
      key   = "ENV"
      value = "develop"
    },
    {
      key   = "ACCOUNTID"
      value = data.aws_caller_identity.current.account_id
    },
    {
      key   = "AWS_REGION"
      value = data.aws_region.current.name
    },
    {
      key   = "DISTRIBUTION"
      value = each.value.distro_id
    },
    {
      key   = "ENV_SECRET_NAME"
      value = each.value.secret
    },
    {
      key   = "GITHUB_TOKEN_SECRET_NAME"
      value = module.github_token_secret.secret_name
    },
  ]
}

# =============================================================================
# BASTION HOST MODULE (ECS Debugging)
# =============================================================================
module "bastion" {
  source = "../../modules/bastion"

  name                = "izakaya-develop"
  vpc_id              = module.networking.vpc_id
  subnet_id           = module.networking.public_subnet_ids[0] # Đặt trong public subnet
  region              = data.aws_region.current.name
  key_pair_name       = "Sotatek-Bastion-KeyPair" # Key pair name
  allowed_cidr_blocks = ["0.0.0.0/0"]             # Change to your IP for security

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
    Purpose     = "ECS Debugging"
  }
}

# =============================================================================
# NOTIFICATION MODULE (Slack Alerts)
# =============================================================================
module "notify" {
  source = "../../modules/notify"

  project           = "izakaya"
  env               = "develop"
  slack_webhook_url = "<your-slack-webhook-url>"

  # CodePipeline ARNs để monitor notifications (Backend + Frontend)
  codepipeline_arns = concat(
    [for k, v in module.codepipeline_be : v.codepipeline_arn],
    [for k, v in module.codepipeline-fe : v.codepipeline_arn]
  )

  depends_on = [module.codepipeline_be, module.codepipeline-fe]
}

# =============================================================================
# SES (Email Sending) for Backend
# =============================================================================
module "ses" {
  source = "../../modules/ses"

  domain              = "dev.horoyoi-game.com"
  zone_id             = data.aws_route53_zone.devops.zone_id
  mail_from_subdomain = "mail"
  enable_mail_from    = true

  tags = {
    Project     = "IzakayaHoroyoiGame"
    Environment = "develop"
    ManagedBy   = "terraform"
  }
}
