resource "aws_secretsmanager_secret" "this" {
  name        = var.name
  description = var.description
  kms_key_id  = var.kms_key_id
  tags        = var.tags
  recovery_window_in_days = 0
}

# Chỉ tạo phiên bản nếu có dữ liệu
resource "aws_secretsmanager_secret_version" "this" {
  count         = length(var.secret_string_map) > 0 ? 1 : 0
  secret_id     = aws_secretsmanager_secret.this.id
  secret_string = jsonencode(var.secret_string_map)
}