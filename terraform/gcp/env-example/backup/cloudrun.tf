module "api" {
  source               = "./modules/cloudrun"
  common               = local.common
  name                 = "api"
  image_name           = "be"
  container_port       = "3333"
  container_min_number = 1 #5 is ok
  container_max_number = 1
  container_memory     = "1024Mi" #2048 is ok
  container_cpu        = "1000m"  #2000 is ok
  # command              = ["uvicorn", "${APP_MODULE}", "--host", "${HOST}", "--port", "${PORT}", "--workers", "${WORKERS}"]
  command = [""]
  # sql_connection_name  = module.db.sql_connection_name
  # vpc_access_connector = module.db.vpc_access_connector
}

# module "fe" {
#   source               = "./modules/cloudrun"
#   common               = local.common
#   name                 = "fe"
#   image_name           = "fe"
#   container_port       = "3001"
#   container_min_number = 1
#   container_max_number = 1
#   container_memory     = "1024Mi"
#   container_cpu        = "1000m"
#   command              = ["yarn", "run", "start"]
#   # sql_connection_name  = module.db.sql_connection_name
#   vpc_access_connector = module.db.vpc_access_connector
# }

### Job
# module "migrations" {
#   source               = "./modules/cloudrun_job"
#   common               = local.common
#   name                 = "migrations"
#   image_name           = "be"
#   container_memory     = "1024Mi"
#   container_cpu        = "1000m"
#   sql_connection_name  = module.db.sql_connection_name
#   vpc_access_connector = module.db.vpc_access_connector
#   command              = ["yarn" , "migrations"]
#   task_count           = 1
# }


# module "bridge" {
#   source               = "./modules/cloudrun"
#   common               = local.common
#   name                 = "bridge"
#   image_name           = "bridge"
#   container_port       = "9022"
#   container_min_number = 1
#   container_max_number = 1
#   container_memory     = "1024Mi"
#   container_cpu        = "1000m"
#   command              = ["yarn" , "run" , "server" ]
#   sql_connection_name  = module.db.sql_connection_name
#   vpc_access_connector = module.db.vpc_access_connector
# }