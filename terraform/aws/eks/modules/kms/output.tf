output "master_key_arn" {
  description = "The ARN of the KMS master key"
  value       = aws_kms_key.master_key.arn
}

output "kms_access_policy_arn" {
  description = "The IAM policy to allow access to the KMS key"
  value       = aws_iam_policy.use_kms.arn
}