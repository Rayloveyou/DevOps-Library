provider "google" {
  project = local.common.project_id
  region  = local.common.region
}
provider "google-beta" {
  project = local.common.project_id
  region  = local.common.region
}


terraform {
  backend "gcs" {
    bucket = "notex-bucket-tfstate-do-not-delete"
    prefix = "prod/shared"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "6.15.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}


