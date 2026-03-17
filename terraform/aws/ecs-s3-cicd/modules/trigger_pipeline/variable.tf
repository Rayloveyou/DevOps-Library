# =============================================================================
# MODULE VARIABLES: trigger_pipeline
# Purpose: Shared CI/CD infrastructure (IAM roles, S3, Lambda)
# Usage: Deploy once for BE, once for FE (or shared if needed)
# =============================================================================

variable "project" {
  type        = string
  description = "Project name - used in resource naming (e.g., 'backend', 'frontend')"
}

variable "env" {
  type        = string
  description = "Environment name - dev, staging, prod"
}

variable "region" {
  type        = string
  description = "AWS region for EventBridge role (e.g., us-east-1)"
}

variable "account_id" {
  type        = string
  description = "AWS account ID for EventBridge role ARN"
}

