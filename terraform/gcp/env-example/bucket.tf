module "static" {
  source   = "../../modules/bucket"
  name     = "static"
  common   = local.common
  location = "US"
}

output "bucket_id" {
  value = module.static.bucket_id
}
output "bucket_name" {
  value = module.static.bucket_name
}
output "bucket_url" {
  value = module.static.bucket_url
}

module "fe_bucket" {
  source        = "../../modules/bucket"
  name          = "fe"
  common        = local.common
  location      = "US"
  public_bucket = true
}
