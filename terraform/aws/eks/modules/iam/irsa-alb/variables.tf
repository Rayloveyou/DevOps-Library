variable "cluster_name" {
  type        = string
  description = "EKS cluster name"
}

variable "namespace" {
  type        = string
  default     = "kube-system"
  description = "Namespace where ALB controller service account is deployed"
}

variable "service_account_name" {
  type        = string
  default     = "aws-load-balancer-controller"
  description = "Name of the service account for ALB controller"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags to attach to resources"
}


variable "oidc_provider_arn" {
  type        = string
  description = "ARN of the OIDC provider"
}

variable "oidc_provider_url" {
  type        = string
  description = "URL of the OIDC provider"
}