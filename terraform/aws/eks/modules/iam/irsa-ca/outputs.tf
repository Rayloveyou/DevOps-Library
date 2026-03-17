output "irsa_ca_role_arn" {
  value = aws_iam_role.cluster_autoscaler_role.arn
}

output "irsa_ca_role_name" {
  value = aws_iam_role.cluster_autoscaler_role.name
}
