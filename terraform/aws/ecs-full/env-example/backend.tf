terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket  = "izakaya-terraform-state"
    key     = "develop/terraform.tfstate"
    region  = "ap-southeast-1" # Changed to Singapore
    encrypt = true
  }
}

provider "aws" {
  region = "ap-southeast-1" # Singapore region

  default_tags {
    tags = {
      Project     = "IzakayaHoroyoiGame"
      Environment = "develop"
      ManagedBy   = "terraform"
    }
  }
}

# AWS provider cho us-east-1 (CloudFront SSL certificates)
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "IzakayaHoroyoiGame"
      Environment = "develop"
      ManagedBy   = "terraform"
    }
  }
}

# Data source để lấy GitHub token từ Secrets Manager (tạm comment vì secret đã bị xóa)
data "aws_secretsmanager_secret_version" "github_token" {
  secret_id = "izakaya-develop-github-token"
}

provider "github" {
  token = data.aws_secretsmanager_secret_version.github_token.secret_string
  owner = "sotatek-dev"
}