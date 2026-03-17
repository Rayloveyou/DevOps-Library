output "secretsmanager_secret_arn" {
  value = aws_secretsmanager_secret.db_credentials.arn
}

output "cluster_endpoint" {
  value = aws_rds_cluster.aurora.endpoint
}

output "cluster_reader_endpoint" {
  value = aws_rds_cluster.aurora.reader_endpoint
}

output "proxy_endpoint" {
  value = aws_db_proxy.aurora_proxy.endpoint
}