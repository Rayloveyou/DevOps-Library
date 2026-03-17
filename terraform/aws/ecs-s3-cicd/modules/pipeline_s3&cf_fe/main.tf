# GitHub provider is configured at root level and inherited by this module
# See: main.tf provider "github" block

resource "aws_codebuild_project" "codebuild" {
  name         = "${var.env}-${var.project}-${var.gitRepo}"
  service_role = var.codebuildRoleArn

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type    = var.codebuild_compute_type
    image           = var.codebuild_image 
    privileged_mode = true
    type            = "LINUX_CONTAINER"
    dynamic "environment_variable"{

      for_each = var.buildspec_variables
      content {
        name = environment_variable.value.key
        value = environment_variable.value.value
        type = try(environment_variable.value.type,"PLAINTEXT")
      }
    }
  }
  source {
    type = "CODEPIPELINE"
    # Read buildspec content from local file and embed inline
    buildspec = file(var.buildspec_file)
  }
}

resource "aws_codepipeline" "codepipeline" {
  name     = "${var.env}-${var.gitRepo}"
  role_arn = var.codepipelineRoleArn

  artifact_store {
    location = var.bucketName
    type     = "S3"
  }

  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "S3"
      version          = "1"
      output_artifacts = ["Source_Artifacts"]

      configuration = {
        S3Bucket    = var.bucketName
        S3ObjectKey = format("%s/%s/%s/metadata.zip", var.organization, var.gitRepo, var.gitBranch)
        PollForSourceChanges = false
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Build"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["Source_Artifacts"]
      output_artifacts = ["Build_Artifacts"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.codebuild.name
      }
    }
  }

}

# GitHub webhook
# Note: owner is configured at provider level, only repository name needed
resource "github_repository_webhook" "bar" {
  count      = var.github_webhook ? 1 : 0
  repository = var.gitRepo

  configuration {
    url          = var.lambda_endpoint
    content_type = "json"
    insecure_ssl = false
    secret       = var.lambda_secret
  }

  events = ["push"]
}

#####EventBridge
resource "aws_cloudwatch_event_rule" "event_rule" {
  #force_destroy = true
  name  = "${var.env}-${var.gitRepo}-S3SourceRule"
  event_pattern = jsonencode({
    source = ["aws.s3"]
    "detail-type" = ["Object Created"]
    detail = {
      bucket = {
        name = ["${var.bucketName}"]
      },
      object = {
        key = [
          {
            prefix = "${var.organization}/${var.gitRepo}/${var.gitBranch}"
          }
        ]
      }
    }
  })
  state = "ENABLED"
}

resource "aws_cloudwatch_event_target" "event_target" {
  rule      = aws_cloudwatch_event_rule.event_rule.name
  arn       = aws_codepipeline.codepipeline.arn
  role_arn  = var.event_role_codepipeline_arn
  target_id = "${var.env}-${var.gitRepo}-codepipeline"
}

# =============================================================================
# OUTPUTS
# =============================================================================
output "codepipeline_arn" {
  description = "ARN of the CodePipeline for frontend"
  value       = aws_codepipeline.codepipeline.arn
}