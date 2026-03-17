output "codebuild_sg_id" {
  value = aws_security_group.codebuild.id
}

output "codepipeline_arn" {
  description = "ARN of the CodePipeline"
  value       = aws_codepipeline.codepipeline.arn
}