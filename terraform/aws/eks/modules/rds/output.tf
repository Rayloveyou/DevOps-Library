output "rds_instance_endpoint" {
  description = "The endpoint of the RDS instance"
  value       = aws_db_instance.db.endpoint
}

output "rds_instance_arn" {
  description = "The endpoint of the RDS instance"
  value       = aws_db_instance.db.arn
}

output "rds_instance_account" {
  description = "This is the AWS account ID of the RDS instance"
  value       = aws_db_instance.db.username
}
