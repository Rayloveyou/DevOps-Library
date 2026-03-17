variable "vpc_id" {
  type        = string
  description = "VPC id where DB subnets exist"
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs for DB subnet group (2 or more recommended)"
}

variable "db_cluster_identifier" {
  type    = string
  default = "aruze-cluster"
}

variable "db_name" {
  type    = string
  default = "aruzedb"
}

variable "master_username" {
  type    = string
  default = "aurora_admin"
}

variable "master_password" {
  type        = string
  default     = ""
  description = "If empty, Terraform generates a random password and stores it in Secrets Manager"
  sensitive   = true
}

variable "instance_type" {
  type    = string
  default = "db.t4g.medium"
}

variable "instance_count" {
  type    = number
  default = 1
}

variable "engine" {
  type    = string
  default = "aurora-postgresql"
}

variable "engine_version" {
  type    = string
  default = "15.4"
}

variable "monitoring_interval" {
  type    = number
  default = 60
}

variable "backup_retention_period_days" {
  type    = number
  default = 7
}

variable "preferred_backup_window" {
  type    = string
  default = "03:00-04:00"
}

variable "parameter_group_family" {
  type    = string
  default = "aurora-postgresql15"
}

variable "proxy_engine_family" {
  type    = string
  default = "POSTGRESQL"
}