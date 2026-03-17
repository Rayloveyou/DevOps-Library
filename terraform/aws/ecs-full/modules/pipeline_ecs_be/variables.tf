variable "organization" {}
variable "gitRepo" {}
variable "gitBranch" {}
variable "codepipelineRoleArn" {}
variable "bucketName" {}
variable "serviceName" {
  type        = string
  description = "Service name"
}
variable "project" {
  type        = string
  description = "Project name"
}

variable "env" {
  type        = string
  description = "Environment name"
}
variable "codebuildRoleArn" {}
variable "codedeployRoleArn" {
  default = ""
}
variable "codebuild_image" {}
variable "codebuild_compute_type" {}
variable "lambda_endpoint" {}
variable "lambda_secret" {}
variable "buildspec_file" {}
variable "buildspec_variables" {
}

variable "ecs_services" {}
variable "ClusterName" {}
variable "github_webhook" {
  
}
variable "enable_vpc_config_codebuild" {
  
}
variable "vpc_id" {
  type = string
  default = ""
}

variable "codebuild_subnets" {
  type = set(string)
  default = []
}

variable "event_role_codepipeline_arn" {
  
}
