# =============================================================================
# ECS MODULE - ELASTIC CONTAINER SERVICE (FARGATE)
# =============================================================================

# =============================================================================
# ECS CLUSTER
# =============================================================================
resource "aws_ecs_cluster" "this" {
  name = var.cluster_name

  tags = merge(var.tags, {
    Name = var.cluster_name
    Type = "ECS Cluster"
  })
}

# =============================================================================
# CLOUDWATCH LOG GROUP
# =============================================================================
resource "aws_cloudwatch_log_group" "this" {
  name              = var.log_group_name
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name = var.log_group_name
    Type = "CloudWatch Logs"
  })
}

# =============================================================================
# SECURITY GROUP FOR ECS SERVICE
# =============================================================================
resource "aws_security_group" "svc" {
  name        = "${var.name}-svc-sg"
  description = "Security group for ECS service - allows traffic from ALB"
  vpc_id      = var.vpc_id

  # Ingress rule - chỉ cho phép traffic từ ALB security group
  ingress {
    description     = "Allow traffic from ALB to ECS service"
    from_port       = var.container_port
    to_port         = var.container_port
    protocol        = "tcp"
    security_groups = [var.alb_sg_id]
  }

  # Egress rule - cho phép tất cả outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-svc-sg"
    Type = "Security Group"
  })
}

# =============================================================================
# ECS TASK DEFINITION
# =============================================================================
resource "aws_ecs_task_definition" "this" {
  family                   = "${var.name}-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory
  
  # IAM roles cho task execution và task
  execution_role_arn = var.execution_role_arn
  task_role_arn      = var.task_role_arn

  # Container definitions
  container_definitions = jsonencode([
    {
      name      = var.container_name != "" ? var.container_name : var.name
      image     = var.image
      essential = true

      # Port mappings
      portMappings = [
        {
          containerPort = var.container_port
          protocol      = "tcp"
        }
      ]
      
      # Log configuration - gửi logs đến CloudWatch
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.this.name
          awslogs-region        = var.region
          awslogs-stream-prefix = var.name
        }
      }
      
      # Environment variables (cơ bản, không sensitive)
      environment = var.environment
      
      # Secrets từ AWS Secrets Manager (nếu cần dùng cách ECS native)
      secrets = [
        for secret in var.secrets : {
          name      = secret.name
          valueFrom = secret.arn
        }
      ]
    }
  ])

  tags = merge(var.tags, {
    Name = "${var.name}-task-definition"
    Type = "Task Definition"
  })
}

# =============================================================================
# ECS SERVICE
# =============================================================================
resource "aws_ecs_service" "this" {
  name            = "${var.name}-service"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  # Network configuration - chạy trong private subnet
  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = concat([aws_security_group.svc.id], var.additional_security_group_ids)
    assign_public_ip = false  # Không assign public IP cho private subnet
  }

  # Load balancer configuration - gắn vào ALB target group
  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = var.container_name != "" ? var.container_name : var.name
    container_port   = var.container_port
  }

  # Deployment circuit breaker - tự động rollback nếu deployment thất bại
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Force new deployment khi cần
  force_new_deployment = var.force_new_deployment
  
  # Enable ECS Exec để có thể debug containers
  enable_execute_command = true

  tags = merge(var.tags, {
    Name = "${var.name}-service"
    Type = "ECS Service"
  })

  # Force replacement when container name changes
  lifecycle {
    create_before_destroy = true
  }
}