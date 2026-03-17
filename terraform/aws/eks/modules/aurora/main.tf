resource "aws_secretsmanager_secret" "db_credentials" {
  name        = "${var.db_cluster_identifier}-connect-credentials"
  description = "Master credentials for ${var.db_cluster_identifier}"
}

resource "aws_secretsmanager_secret_version" "db_credentials_version" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.master_username
    password = var.master_password
  })
}

data "aws_vpc" "selected" {
  id = var.vpc_id
}

resource "aws_security_group" "db_sg" {
  name        = "${var.db_cluster_identifier}-sg"
  description = "Security group for Aurora cluster"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.selected.cidr_block]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "aurora_subnets" {
  name       = lower("${var.db_cluster_identifier}-subnet-group")
  subnet_ids = var.private_subnet_ids
  tags = {
    Name = "${var.db_cluster_identifier}-subnet-group"
  }
}

resource "aws_iam_role" "rds_monitoring_role" {
  name = "${var.db_cluster_identifier}-rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "monitoring.rds.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "rds_monitoring_attachment" {
  role       = aws_iam_role.rds_monitoring_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_iam_role" "rds_proxy_role" {
  name = "${var.db_cluster_identifier}-rds-proxy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "rds.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "proxy_secrets" {
  name = "PullSecretsPolicy"
  role = aws_iam_role.rds_proxy_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = aws_secretsmanager_secret.db_credentials.arn
      }
    ]
  })
}

resource "aws_rds_cluster_parameter_group" "aurora_pg" {
  name        = lower("${var.db_cluster_identifier}-paramgrp")
  family      = var.parameter_group_family
  description = "Custom parameters for ${var.db_cluster_identifier}"
}

resource "aws_rds_cluster" "aurora" {
  cluster_identifier = var.db_cluster_identifier
  engine             = var.engine
  engine_version     = var.engine_version
  database_name      = var.db_name
  master_username    = var.master_username
  master_password    = var.master_password

  db_subnet_group_name    = aws_db_subnet_group.aurora_subnets.name
  vpc_security_group_ids  = [aws_security_group.db_sg.id]
  backup_retention_period = var.backup_retention_period_days
  preferred_backup_window = var.preferred_backup_window

  enabled_cloudwatch_logs_exports = ["audit", "error", "general", "instance", "slowquery"]

  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.aurora_pg.name

  skip_final_snapshot       = true
  final_snapshot_identifier = "${var.db_cluster_identifier}-final-snapshot"

  tags = {
    Name = var.db_cluster_identifier
  }
}

resource "aws_rds_cluster_instance" "aurora_instances" {
  count               = var.instance_count
  identifier          = "${var.db_cluster_identifier}-instance-${count.index + 1}"
  cluster_identifier  = aws_rds_cluster.aurora.id
  instance_class      = var.instance_type
  engine              = var.engine
  engine_version      = var.engine_version
  monitoring_interval = var.monitoring_interval
  monitoring_role_arn = aws_iam_role.rds_monitoring_role.arn
  publicly_accessible = false
  db_subnet_group_name = aws_db_subnet_group.aurora_subnets.name

  auto_minor_version_upgrade = false

  tags = {
    Name = "${var.db_cluster_identifier}-instance-${count.index + 1}"
  }
}

resource "aws_db_proxy" "aurora_proxy" {
  name                   = lower("${var.db_cluster_identifier}-proxy")
  debug_logging          = false
  engine_family          = var.proxy_engine_family
  idle_client_timeout    = 1800
  require_tls            = true
  role_arn               = aws_iam_role.rds_proxy_role.arn
  vpc_subnet_ids         = var.private_subnet_ids
  vpc_security_group_ids = [aws_security_group.db_sg.id]

  auth {
    auth_scheme = "SECRETS"
    secret_arn  = aws_secretsmanager_secret.db_credentials.arn
    iam_auth    = "DISABLED"
  }

  tags = {
    Name = "${var.db_cluster_identifier}-proxy"
  }
}

resource "aws_db_proxy_target" "aurora_proxy_target" {
  db_proxy_name         = aws_db_proxy.aurora_proxy.name
  target_group_name     = "default"
  db_cluster_identifier = aws_rds_cluster.aurora.id
}

resource "aws_cloudwatch_log_group" "aurora_log_group" {
  name              = "/aws/rds/${var.db_cluster_identifier}"
  retention_in_days = 7
}