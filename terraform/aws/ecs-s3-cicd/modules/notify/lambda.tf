resource "aws_iam_role" "lambda_role" {
  name = "${var.env}-${var.project}-webhook-notify"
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
        }
      ]
    })
  }
}

data "archive_file" "zipit" {
  type        = "zip"
  source_file = "${path.module}/lambda.py"
  output_path = "${var.env}-${var.project}-lambda-${random_string.r.result}.zip"
}

resource "random_string" "r" {
  length  = 5
  special = false
}

resource "aws_lambda_layer_version" "lambda_layer" {
  description         = "lambda layer for httplib2"
  filename            = "${path.module}/lambda_layer/python.zip"
  layer_name          = "httplib2"
  compatible_runtimes = ["python3.11"]
  source_code_hash    = filebase64sha256("${path.module}/lambda_layer/python.zip")
}

resource "aws_lambda_function" "lambda" {

  function_name    = "${var.env}-${var.project}-webhook-notify"
  filename         = data.archive_file.zipit.output_path
  handler          = "lambda.lambda_handler"
  role             = aws_iam_role.lambda_role.arn
  layers           = [aws_lambda_layer_version.lambda_layer.arn]
  publish          = "false"
  runtime          = "python3.12"
  source_code_hash = data.archive_file.zipit.output_base64sha256
  timeout          = "30"
  environment {
    variables = {
      WEBHOOK_URL           = var.destination_webhook_url
      NOTIFICATION_PLATFORM = var.notification_platform
    }
  }
}

