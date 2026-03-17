# -----------------------------------------------------------------
# CODESTAR NOTIFICATIONS SERVICE-LINKED ROLE
# Import existing role or create new one for fresh AWS accounts
# -----------------------------------------------------------------
resource "aws_iam_service_linked_role" "codestar_notifications" {
  aws_service_name = "codestar-notifications.amazonaws.com"
  description      = "Service-linked role for AWS CodeStar Notifications"
}

# -----------------------------------------------------------------
# CREATE AWS SNS TO LAMBDA
# -----------------------------------------------------------------
# create if specified
resource "aws_sns_topic" "sns_notify_topic" {
  name  = "${var.env}-${var.project}-topic-notify"
}

# -----------------------------------------------------------------
# SUBSCRIBE LAMBDA FUNCTION TO SNS TOPIC
# -----------------------------------------------------------------
resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.sns_notify_topic.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.lambda.arn
}

# -----------------------------------------------------------------
# ENABLE SNS TOPIC AS LAMBDA FUNCTION TRIGGER
# -----------------------------------------------------------------

resource "aws_lambda_permission" "lambda_with_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lambda.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.sns_notify_topic.arn
}

resource "aws_sns_topic_policy" "default" {
  arn = aws_sns_topic.sns_notify_topic.arn

  policy = data.aws_iam_policy_document.sns_topic_policy.json
}

data "aws_iam_policy_document" "sns_topic_policy" {
  policy_id = "__default_policy_ID"

  statement {
    actions = [
      "SNS:Subscribe",
      "SNS:SetTopicAttributes",
      "SNS:RemovePermission",
      "SNS:Receive",
      "SNS:Publish",
      "SNS:ListSubscriptionsByTopic",
      "SNS:GetTopicAttributes",
      "SNS:DeleteTopic",
      "SNS:AddPermission",
    ]

    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    resources = [
      aws_sns_topic.sns_notify_topic.arn,
    ]

    sid = "__default_statement_ID"
  }

  statement {
    actions = [
      "SNS:Publish",
    ]

    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["codestar-notifications.amazonaws.com"]
    }

    resources = [
      aws_sns_topic.sns_notify_topic.arn,
    ]
  }

}

# -----------------------------------------------------------------
# CODESTAR NOTIFICATIONS RULE (CodePipeline → SNS)
# Support multiple pipelines (BE + FE)
# -----------------------------------------------------------------
resource "aws_codestarnotifications_notification_rule" "pipeline_notifications" {
  count = length(var.codepipeline_arns)

  detail_type    = "FULL"
  event_type_ids = [
    "codepipeline-pipeline-pipeline-execution-failed",
    "codepipeline-pipeline-pipeline-execution-canceled",
    "codepipeline-pipeline-pipeline-execution-started",
    "codepipeline-pipeline-pipeline-execution-resumed",
    "codepipeline-pipeline-pipeline-execution-succeeded",
    "codepipeline-pipeline-pipeline-execution-superseded"
  ]

  name     = "${var.env}-${var.project}-pipeline-notifications-${count.index}"
  resource = var.codepipeline_arns[count.index]

  target {
    address = aws_sns_topic.sns_notify_topic.arn
    type    = "SNS"
  }

  tags = {
    Environment   = var.env
    Project       = var.project
    PipelineIndex = count.index
  }

  # Wait for service-linked role to exist
  depends_on = [aws_iam_service_linked_role.codestar_notifications]
}