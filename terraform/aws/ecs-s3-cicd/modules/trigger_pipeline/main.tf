# =============================================================================
# IAM ROLE: CodePipeline
# Purpose: Cho phép CodePipeline orchestrate CI/CD workflow
# Permissions: S3, CodeBuild, CodeDeploy access
# =============================================================================
resource "aws_iam_role" "pipeline_role" {
  name = "${var.env}-${var.project}-codepipeline-role"

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "codepipeline.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF
}

# Policy: Inline policy cho CodePipeline role
# Grants: S3 artifact access, CodeBuild start, CodeDeploy permissions
resource "aws_iam_role_policy" "codepipeline_policy" {
  role = aws_iam_role.pipeline_role.id

  policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect":"Allow",
      "Action": [
        "s3:GetObject",
        "s3:GetObjectVersion",
        "s3:GetBucketVersioning",
        "s3:PutObjectAcl",
        "s3:PutObject"
      ],
      "Resource": [
        "${aws_s3_bucket.bucket_artifact.arn}",
        "${aws_s3_bucket.bucket_artifact.arn}/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "codebuild:BatchGetBuilds",
        "codebuild:StartBuild"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "codedeploy:*"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "*"
      ],
      "Resource": "*"
    }

  ]
}
EOF
}

# =============================================================================
# IAM ROLE: CodeBuild
# Purpose: Cho phép CodeBuild build Docker images hoặc frontend assets
# Permissions: ECR push, S3 upload, CloudFront invalidation, Secrets access
# =============================================================================
resource "aws_iam_role" "codebuild_role" {
  name = "${var.env}-${var.project}-codebuild-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codebuild.amazonaws.com"
        }
      }
    ]
  })

}

# Policy: CodeBuild inline policy with comprehensive permissions
# Includes: Logs, SSM, Secrets, EC2, ECR, S3, CloudFront
resource "aws_iam_role_policy" "s3_policy_cicd" {
  role = aws_iam_role.codebuild_role.name

  policy = jsonencode(
    {
      Version = "2012-10-17",
      Statement = [
        {
          Effect = "Allow",
          Resource = [
            "*"
          ],
          Action = [
            "logs:*",
            "ssm:*",
            "secretsmanager:*"
          ]
        },
        {
          Effect = "Allow",
          Resource = [
            "*"
          ],
          Action = [
            "ec2:DescribeSecurityGroups",
            "ec2:DescribeVpcs",
            "ec2:DescribeSubnets",
            "ec2:*"
          ]
        },
        {
          Effect = "Allow",
          Resource = [
            "*"
          ],
          Action = [
            "ecr:GetDownloadUrlForLayer",
            "ecr:BatchGetImage",
            "ecr:CompleteLayerUpload",
            "ecr:UploadLayerPart",
            "ecr:InitiateLayerUpload",
            "ecr:BatchCheckLayerAvailability",
            "ecr:GetAuthorizationToken",
            "ecr:PutImage"
          ]
        },
        {
          Effect = "Allow",
          Resource = [
            "*"
          ],
          Action = [
            "ssm:DescribeParameters",
            "ssm:GetParameter"
          ]
        },
        {
          Effect = "Allow",
          Resource = [
            "*"
          ],
          Action = [
            "s3:PutObject",
            "s3:GetObject",
            "s3:ListBucket",
            "s3:DeleteObject"
          ]
        },
        {
          Action = [
            "cloudfront:CreateInvalidation",
            "cloudfront:GetDistribution",
            "cloudfront:GetStreamingDistribution",
            "cloudfront:GetDistributionConfig",
            "cloudfront:GetInvalidation",
            "cloudfront:ListInvalidations",
            "cloudfront:ListStreamingDistributions",
            "cloudfront:ListDistributions"
          ],
          Effect = "Allow",
          Resource = [
            "*"
          ],
        },
        {
          Effect = "Allow",
          Resource = [
            aws_s3_bucket.bucket_artifact.arn,
            "${aws_s3_bucket.bucket_artifact.arn}/*"
          ],
          Action = [
            "s3:GetObject",
            "s3:PutObject",
            "s3:PutObjectTagging",
            "s3:GetObjectVersion",
            "s3:GetBucketVersioning",
          ]
        }
      ]
    }
  )
}

# =============================================================================
# S3 ARTIFACT BUCKET
# Purpose: Lưu source code từ GitHub và CodePipeline artifacts
# Structure: {org}/{repo}/{branch}/metadata.zip
# Features: Versioning, EventBridge notifications
# =============================================================================

# Random suffix to ensure bucket name uniqueness
resource "random_string" "bucket-prefix" {
  length  = 8
  special = false
  upper   = false
}

# S3 bucket: {env}-{project}-codepipeline-bucket-{random}
resource "aws_s3_bucket" "bucket_artifact" {
  bucket        = "${var.env}-${var.project}-codepipeline-bucket-${random_string.bucket-prefix.result}"
  force_destroy = true
}

# Enable EventBridge notifications
# Allows EventBridge rules to detect S3 object creation events
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket      = aws_s3_bucket.bucket_artifact.id
  eventbridge = true
}

# Enable versioning to track artifact history
resource "aws_s3_bucket_versioning" "bucket_artifact" {
  bucket = aws_s3_bucket.bucket_artifact.id
  versioning_configuration {
    status = "Enabled"
  }
}

# =============================================================================
# IAM ROLE: EventBridge
# Purpose: Cho phép EventBridge trigger CodePipeline executions
# Permissions: codepipeline:StartPipelineExecution
# =============================================================================
resource "aws_iam_role" "event_role" {
  name = "${var.env}-${var.project}-event_role_codepipeline"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "events.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  # Inline policy: Allow EventBridge to start pipeline executions
  inline_policy {
    name = "eb-pipeline-execution"
    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [{
        Effect = "Allow"
        Action = "codepipeline:StartPipelineExecution"
        Resource = "arn:aws:codepipeline:${var.region}:${var.account_id}:*"
      }]
    })
  }
}