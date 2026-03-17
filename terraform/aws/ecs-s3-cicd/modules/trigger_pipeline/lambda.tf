# =============================================================================
# LAMBDA FUNCTION: GitHub Webhook Handler
# Purpose: Nhận GitHub webhooks, download source, upload lên S3
# Flow: GitHub → Lambda → Download source → Upload S3 → Trigger EventBridge
# =============================================================================

# IAM Role: Lambda execution role
# Permissions: CloudWatch Logs, S3 bucket access
resource "aws_iam_role" "lambda_role" {
  name = "${var.env}-${var.project}-webhook-endpoint"
  assume_role_policy = jsonencode({
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
  inline_policy {
    name = "${var.env}-${var.project}-executionrole"

    policy = jsonencode({
      Version = "2012-10-17"
      Statement = [
        {
          Action = [

            "cloudwatch:*",
            "logs:*"
          ]
          Effect   = "Allow"
          Resource = "*"
        },
        {
          Action = [
            "s3:*"
          ]
          Effect   = "Allow"
          Resource = ["${aws_s3_bucket.bucket_artifact.arn}", "${aws_s3_bucket.bucket_artifact.arn}/*"]
        }
      ]
    })
  }
}

# Package lambda.py into zip for deployment
data "archive_file" "zipit" {
  type        = "zip"
  source_file = "${path.module}/lambda.py"
  output_path = "${var.env}-${var.project}-lambda-${random_string.r.result}.zip"
}

# Random string: Lambda package filename suffix
resource "random_string" "r" {
  length  = 5
  special = false
}

# Random string: GitHub webhook secret for signature verification
resource "random_string" "secret" {
  length  = 16
  special = false
}

# Lambda Function: GitHub webhook handler
# Runtime: Python 3.9
# Handler: lambda.lambda_handler
# Timeout: 30s (enough for download + upload)
# Env vars: BUCKET (artifact bucket), SECRET_KEY (webhook secret)
resource "aws_lambda_function" "lambda" {

  function_name    = "${var.env}-${var.project}-webhook-endpoint"
  filename         = data.archive_file.zipit.output_path
  handler          = "lambda.lambda_handler"
  role             = aws_iam_role.lambda_role.arn
  publish          = "false"
  runtime          = "python3.9"
  source_code_hash = filebase64sha256("${data.archive_file.zipit.output_path}")
  timeout          = "30"
  environment {
    variables = {
      BUCKET     = aws_s3_bucket.bucket_artifact.id
      SECRET_KEY = random_string.secret.result
    }
  }
}

# Lambda Function URL: Public HTTPS endpoint
# Authorization: NONE (security via webhook signature verification in code)
# Used as GitHub webhook URL
resource "aws_lambda_function_url" "test_latest" {
  function_name      = aws_lambda_function.lambda.function_name
  authorization_type = "NONE"
}