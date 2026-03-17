resource "aws_db_subnet_group" "db_sg" {
  subnet_ids = var.subnet_ids
  name       = lower("${var.project}-db-subnet-group")
}

resource "aws_security_group" "rds_sg" {
  vpc_id = var.vpc_id
  name   = lower("${var.project}-rds-sg")

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = concat([var.public_sg_id, var.private_sg_id], var.eks_security_group_ids)
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_instance" "db" {
  identifier                   = lower("${var.project}-db")
  engine                       = "postgres"
  engine_version               = "14.17"
  instance_class               = "db.t4g.micro"
  allocated_storage            = 50
  storage_type                 = "gp3"
  db_subnet_group_name         = aws_db_subnet_group.db_sg.id
  vpc_security_group_ids       = [aws_security_group.rds_sg.id]
  multi_az                     = false
  publicly_accessible          = false
  username                     = var.rds_admin_user
  password                     = var.rds_admin_pw
  performance_insights_enabled = true
  deletion_protection          = false
  skip_final_snapshot = true

  tags = {
    Name = "${var.project}-db"
  }

  lifecycle {
    prevent_destroy = false
  }
}
