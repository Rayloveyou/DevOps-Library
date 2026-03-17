output "bucket_name" {
  value = aws_s3_bucket.this.bucket
}

output "s3_deploy_static_policy_arn" {
  value = aws_iam_policy.cd_s3.arn
}