variable "project" {
  description = "Project name"
  type        = string
}

variable "env" {
  description = "Environment"
  type        = string
}

variable "destination_webhook_url" {
  description = "Webhook URL for notifications (supports Slack, Google Chat, Discord, etc.)"
  type        = string
}

variable "notification_platform" {
  description = "Notification platform type: slack, google_chat, or generic"
  type        = string
  default     = "slack"
  validation {
    condition     = contains(["slack", "google_chat", "generic"], var.notification_platform)
    error_message = "Platform must be one of: slack, google_chat, generic"
  }
}

variable "codepipeline_arns" {
  description = "List of CodePipeline ARNs to monitor for notifications"
  type        = list(string)
  default     = []
}