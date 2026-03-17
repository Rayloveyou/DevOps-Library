# ##########################################
# # Common IAM Instance Profile
# ##########################################
resource "aws_iam_instance_profile" "eks_node_profile_common" {
  name = "${var.project}-eks-node-profile-common"
  role = aws_iam_role.eks_node_role_common.name
}

##########################################
# EKS Node Group for Runner (GHA Runner)
##########################################
resource "aws_launch_template" "runner" {
  name_prefix   = "${var.project}-runner-node-"
  description   = "Launch template for ${var.project} runner worker nodes (GHA Runner)"
  instance_type = "t3.medium"

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.private_sg_id, module.eks.node_security_group_id]
  }

  key_name      = var.ssh_key
  ebs_optimized = true

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 30
      volume_type           = "gp3"
      delete_on_termination = true
      iops                  = 3000
      throughput            = 150
      encrypted             = false
    }
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      "Name"                                                 = "${var.project}-runner-worker"
      "k8s.io/cluster-autoscaler/enabled"                    = "true"
      "k8s.io/cluster-autoscaler/${module.eks.cluster_name}" = "owned"
      "node.kubernetes.io/environment"                       = "common"
      "node.kubernetes.io/business"                          = "runner"
      "node.kubernetes.io/lifecycle"                         = "ondemand"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_eks_node_group" "runner" {
  cluster_name           = module.eks.cluster_name
  node_role_arn          = aws_iam_role.eks_node_role_common.arn
  subnet_ids             = var.vpc_private_subnets
  node_group_name_prefix = "${var.project}-runner-worker-"

  scaling_config {
    desired_size = 0
    max_size     = 4
    min_size     = 0
  }

  capacity_type = "ON_DEMAND"
  launch_template {
    id      = aws_launch_template.runner.id
    version = aws_launch_template.runner.latest_version
  }

  labels = {
    "node.kubernetes.io/environment" = "common"
    "node.kubernetes.io/business"    = "runner"
    "node.kubernetes.io/lifecycle"   = "ondemand"
  }

  taint {
    key    = "dedicated"
    value  = "gha-runner"
    effect = "NO_SCHEDULE"
  }

  lifecycle {
    ignore_changes = [
      launch_template,
      scaling_config[0].desired_size
    ]
  }

  depends_on = [
    aws_launch_template.runner
  ]
}

##########################################
# EKS Node Group for Application
##########################################
resource "aws_launch_template" "application" {
  name_prefix   = "${var.project}-application-node-"
  description   = "Launch template for ${var.project} application worker nodes"
  instance_type = "t3.large"

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.private_sg_id, module.eks.node_security_group_id]
  }

  key_name      = var.ssh_key
  ebs_optimized = true

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 50
      volume_type           = "gp3"
      delete_on_termination = true
      iops                  = 3000
      throughput            = 150
      encrypted             = false
    }
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      "Name"                                                 = "${var.project}-application-worker"
      "k8s.io/cluster-autoscaler/enabled"                    = "true"
      "k8s.io/cluster-autoscaler/${module.eks.cluster_name}" = "owned"
      "node.kubernetes.io/environment"                       = "common"
      "node.kubernetes.io/business"                          = "application"
      "node.kubernetes.io/lifecycle"                         = "ondemand"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_eks_node_group" "application" {
  cluster_name           = module.eks.cluster_name
  node_role_arn          = aws_iam_role.eks_node_role_common.arn
  subnet_ids             = var.vpc_private_subnets
  node_group_name_prefix = "${var.project}-application-worker-"

  scaling_config {
    desired_size = 1
    max_size     = 8
    min_size     = 1
  }

  capacity_type = "ON_DEMAND"
  launch_template {
    id      = aws_launch_template.application.id
    version = aws_launch_template.application.latest_version
  }

  labels = {
    "node.kubernetes.io/environment" = "common"
    "node.kubernetes.io/business"    = "application"
    "node.kubernetes.io/lifecycle"   = "ondemand"
  }

  taint {
    key    = "dedicated"
    value  = "application"
    effect = "NO_SCHEDULE"
  }

  lifecycle {
    ignore_changes = [
      launch_template,
      scaling_config[0].desired_size
    ]
  }

  depends_on = [
    aws_launch_template.application
  ]
}

##########################################
# EKS Node Group for Common workloads
##########################################
resource "aws_launch_template" "common" {
  name_prefix   = "${var.project}-common-node-"
  description   = "Launch template for ${var.project} common worker nodes"
  instance_type = "t3.large"

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.private_sg_id, module.eks.node_security_group_id]
  }

  key_name      = var.ssh_key
  ebs_optimized = true

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = 50
      volume_type           = "gp3"
      delete_on_termination = true
      iops                  = 3000
      throughput            = 150
      encrypted             = false
    }
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      "Name"                                                 = "${var.project}-common-worker"
      "k8s.io/cluster-autoscaler/enabled"                    = "true"
      "k8s.io/cluster-autoscaler/${module.eks.cluster_name}" = "owned"
      "node.kubernetes.io/environment"                       = "common"
      "node.kubernetes.io/business"                          = "common"
      "node.kubernetes.io/lifecycle"                         = "ondemand"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_eks_node_group" "common" {
  cluster_name           = module.eks.cluster_name
  node_role_arn          = aws_iam_role.eks_node_role_common.arn
  subnet_ids             = var.vpc_private_subnets
  node_group_name_prefix = "${var.project}-common-worker-"

  scaling_config {
    desired_size = 1
    max_size     = 8
    min_size     = 1
  }

  capacity_type = "ON_DEMAND"
  launch_template {
    id      = aws_launch_template.common.id
    version = aws_launch_template.common.latest_version
  }

  labels = {
    "node.kubernetes.io/environment" = "common"
    "node.kubernetes.io/business"    = "common"
    "node.kubernetes.io/lifecycle"   = "ondemand"
  }

  # No taints for common - accepts any workload

  lifecycle {
    ignore_changes = [
      launch_template,
      scaling_config[0].desired_size
    ]
  }

  depends_on = [
    aws_launch_template.common
  ]
}