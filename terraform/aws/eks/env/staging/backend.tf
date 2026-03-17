terraform {
  required_version = ">= 1.1"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
  alias = "us_east_1"
}

terraform {
  backend "s3" {
    bucket         = "datnx-eks-tfstate"
    key            = "staging/terraform.tfstate"
    region        = "us-east-1"
    encrypt        = true
  }
}
