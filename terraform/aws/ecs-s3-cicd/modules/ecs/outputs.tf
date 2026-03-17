output "cluster_name"        { value = aws_ecs_cluster.this.name }
output "cluster_arn"         { value = aws_ecs_cluster.this.arn }
output "log_group_name"      { value = aws_cloudwatch_log_group.this.name }
output "service_name"        { value = aws_ecs_service.this.name }
output "task_definition_arn" { value = aws_ecs_task_definition.this.arn }
output "service_sg_id"       { value = aws_security_group.svc.id }
output "container_name" {
  value = var.container_name != "" ? var.container_name : var.name
}