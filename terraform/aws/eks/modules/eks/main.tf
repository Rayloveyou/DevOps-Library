module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.6.1"

  name               = "${var.project}-cluster"
  kubernetes_version = var.eks_cluster_version

  vpc_id     = var.vpc_id
  subnet_ids = var.vpc_private_subnets

  endpoint_private_access = true
  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.admin_cidrs

  enable_irsa         = true
  authentication_mode = "API"

  create_kms_key    = false
  encryption_config = null

  create_cloudwatch_log_group = true
  cloudwatch_log_group_retention_in_days = 7
  enabled_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"]

  tags = {
    "karpenter.sh/discovery" = "${var.project}-cluster"
  }
}

###########################################################
# Create a security group for all nodes in the cluster
###########################################################
resource "aws_security_group_rule" "allow_traffic_from_public_subnet" {
  description              = "Allow traffic from public subnet"
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.node_security_group_id
  source_security_group_id = var.public_sg_id
}

resource "aws_security_group_rule" "allow_traffic_from_alb" {
  description              = "Allow traffic from ALB"
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.node_security_group_id
  source_security_group_id = var.alb_sg_id
}

resource "aws_security_group_rule" "allow_traffic_control_plane" {
  description              = "Allow traffic from control plane"
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.node_security_group_id
  source_security_group_id = module.eks.cluster_security_group_id
}

resource "aws_security_group_rule" "allow_traffic_node_group" {
  description              = "Allow traffic from node group"
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.cluster_security_group_id
  source_security_group_id = module.eks.node_security_group_id
}

###########################################################
# Tags for Karpenter discovery
###########################################################
resource "aws_ec2_tag" "karpenter_cluster_sg" {
  resource_id = module.eks.cluster_security_group_id
  key         = "karpenter.sh/discovery"
  value       = module.eks.cluster_name
}

resource "aws_ec2_tag" "karpenter_node_sg" {
  resource_id = module.eks.node_security_group_id
  key         = "karpenter.sh/discovery"
  value       = module.eks.cluster_name
}