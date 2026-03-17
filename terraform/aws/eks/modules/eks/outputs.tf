output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = module.eks.cluster_certificate_authority_data
}

output "cluster_endpoint" {
  description = "Endpoint for your Kubernetes API server"
  value       = module.eks.cluster_endpoint
}

output "cluster_id" {
  description = "The ID of the EKS cluster. Note: currently a value is returned only for local EKS clusters created on Outposts"
  value       = module.eks.cluster_id
}

output "cluster_autoscaler_role_arn" {
  value       = module.cluster_autoscaler_irsa.arn
  description = "The ARN of the IAM role created for the Cluster Autoscaler"
}

output "load_balancer_controller_role_arn" {
  value       = module.aws_lb_controller_irsa.arn
  description = "The ARN of the IAM role created for the Load Balancer Controller"
}

output "node_profile_arn" {
  description = "The ARN of the node instance profile"
  value       = module.eks.node_iam_role_arn
}

output "cluster_security_group_id" {
  description = "The ID of the EKS cluster security group"
  value       = module.eks.cluster_security_group_id
}

output "node_security_group_id" {
  description = "The ID of the EKS node security group"
  value       = module.eks.node_security_group_id
}