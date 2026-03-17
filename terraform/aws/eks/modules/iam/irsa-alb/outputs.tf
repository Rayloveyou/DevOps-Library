output "alb_role_arn" {
  value       = aws_iam_role.alb.arn
  description = "IAM Role ARN for ALB Controller"
}