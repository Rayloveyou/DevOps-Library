variable "oidc_provider_arn" {
  type = string
}

variable "oidc_provider_url" {
  type = string
}

variable "namespace" {
  type    = string
  default = "karpenter"
}

variable "service_account_name" {
  type    = string
  default = "karpenter"
}


variable "cluster_name" {
  type = string
}


variable "tags" {
  type = map(string)
}

variable "node_role_type" {
   description = "Type of node"
   type = string
   default = "EC2_LINUX"
}