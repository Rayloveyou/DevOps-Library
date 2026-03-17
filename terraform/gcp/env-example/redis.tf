module "redis" {
  source             = "../../modules/memorystore"
  common             = local.common
  name               = "1"
  redis_version      = "REDIS_6_X"
  authorized_network = module.vpc.vpc_network
  connect_mode       = "PRIVATE_SERVICE_ACCESS"
  memory_size_gb     = "2"
  vpc_network        = module.vpc.vpc_network
}


