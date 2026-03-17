
// Network  
module "vpc" {
  source      = "../../modules/vpc"
  common      = local.common
  ip_cidr_range_public = "10.0.0.0/24" 
  ip_cidr_range_private = "10.0.1.0/24"
  global_address_name = "private-ip-address"
}

// Registry
module "registry" {
  source         = "../../modules/artifact-registry"
  common         = local.common
  container_repo = ["all"]
}


##########################################
## Create github webhook for Cloudbuild ##
# provider "github" {
#   token = var.OAuthToken
#   owner = "sota-labs"
# }

# module "webhook" {
#   for_each   = { for github in var.github_repos : github["name"] => github }
#   source     = "./modules/github-webhook"
#   repository = each.value.name
#   github_url = 
#   webhook_secret = module.secret_manager.webhook_secret_id
# }

