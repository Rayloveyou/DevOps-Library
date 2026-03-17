# =============================================================================
# MODULE OUTPUTS: trigger_pipeline
# Used by: pipeline_ecs_be, pipeline_s3&cf_fe modules
# =============================================================================

# S3 artifact bucket name
# Used as: bucketName in pipeline modules
output "s3_bucket" {
  description = "S3 bucket name for storing source code and artifacts"
  value       = aws_s3_bucket.bucket_artifact.bucket
}

# CodeBuild IAM role ARN
# Used as: codebuildRoleArn in pipeline modules
output "codebuild_role_arn" {
  description = "IAM role ARN for CodeBuild projects"
  value       = aws_iam_role.codebuild_role.arn
}

# CodePipeline IAM role ARN
# Used as: codepipelineRoleArn in pipeline modules
output "codepipeline_role_arn" {
  description = "IAM role ARN for CodePipeline"
  value       = aws_iam_role.pipeline_role.arn
}

# Lambda webhook endpoint URL
# Used as: lambda_endpoint in pipeline modules (GitHub webhook URL)
output "lambda_endpoint" {
  description = "Lambda function URL for GitHub webhooks"
  value       = aws_lambda_function_url.test_latest.function_url
}

# Lambda webhook secret
# Used as: lambda_secret in pipeline modules (GitHub webhook secret)
output "secret_key" {
  description = "Secret key for GitHub webhook signature verification"
  value       = random_string.secret.result
  sensitive   = true
}

# EventBridge IAM role ARN
# Used as: event_role_codepipeline_arn in pipeline modules
output "event_role_codepipeline_arn" {
  description = "IAM role ARN for EventBridge to trigger CodePipeline"
  value       = aws_iam_role.event_role.arn
}
