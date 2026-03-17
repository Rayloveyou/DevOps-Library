# =============================================================================
# IAM ECS MODULE - IAM ROLES CHO ECS
# =============================================================================

# =============================================================================
# ECS EXECUTION ROLE
# =============================================================================
resource "aws_iam_role" "execution" {
  name = "${var.name_prefix}-execution-role"

  # Trust policy - cho phép ECS assume role này
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.name_prefix}-execution-role"
    Type = "IAM Role"
  }
}

# =============================================================================
# ECS TASK ROLE
# =============================================================================
resource "aws_iam_role" "task" {
  name = "${var.name_prefix}-task-role"

  # Trust policy - cho phép ECS assume role này
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.name_prefix}-task-role"
    Type = "IAM Role"
  }
}

# =============================================================================
# POLICY ATTACHMENTS
# =============================================================================

# Attach AWS managed policy cho ECS execution role
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Attach policy cho phép đọc secrets từ Secrets Manager
resource "aws_iam_role_policy" "secrets_access" {
  name = "${var.name_prefix}-secrets-access"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = var.secret_arns
      }
    ]
  })
}

# Attach policy cho phép task role truy cập các AWS services cần thiết
resource "aws_iam_role_policy" "task_permissions" {
  name = "${var.name_prefix}-task-permissions"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = var.secret_arns
      }
    ]
  })
}

# Allow ECS task role to send email via SES
resource "aws_iam_role_policy" "task_ses_send" {
  name = "${var.name_prefix}-task-ses-send"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = [
          "ses:SendEmail",
          "ses:SendRawEmail"
        ]
        Resource = "*"
      }
    ]
  })
}

# Allow ECS task role to interact with specific S3 buckets/objects when provided
resource "aws_iam_role_policy" "task_s3_access" {
  count = length(var.s3_bucket_arns) + length(var.s3_object_arns) > 0 ? 1 : 0

  name = "${var.name_prefix}-task-s3-access"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      length(var.s3_bucket_arns) > 0 ? [
        {
          Effect   = "Allow"
          Action   = [
            "s3:ListBucket"
          ]
          Resource = var.s3_bucket_arns
        }
      ] : [],
      length(var.s3_object_arns) > 0 ? [
        {
          Effect   = "Allow"
          Action   = [
            "s3:PutObject",
            "s3:PutObjectAcl",
            "s3:GetObject",
            "s3:GetObjectVersion"
          ]
          Resource = var.s3_object_arns
        }
      ] : []
    )
  })
}
