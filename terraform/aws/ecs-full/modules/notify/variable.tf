variable "project" {
  description = "Project name"
  type        = string
}

variable "env" {
  description = "Environment"
  type        = string
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for notifications"
  type        = string
}

variable "codepipeline_arns" {
  description = "List of CodePipeline ARNs to monitor for notifications"
  type        = list(string)
  default     = []
}