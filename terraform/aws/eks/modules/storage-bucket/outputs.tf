output "bucket_name" {
  description = "The name of the S3 bucket"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "The ARN of the S3 bucket"
  value       = aws_s3_bucket.this.arn
}

output "bucket_domain_name" {
  description = "The bucket domain name"
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "presigner_access_key_id" {
  description = "Access key ID for presigner IAM user"
  value       = aws_iam_access_key.presigner_key.id
  sensitive   = true
}

output "presigner_secret_access_key" {
  description = "Secret access key for presigner IAM user"
  value       = aws_iam_access_key.presigner_key.secret
  sensitive   = true
}
