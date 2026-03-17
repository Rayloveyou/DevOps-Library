resource "aws_eks_access_entry" "eks_admin_entry" {
  cluster_name  = module.eks.cluster_name
  principal_arn = var.iam_cluster_management_role
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "eks_admin_assoc" {
  cluster_name  = module.eks.cluster_name
  principal_arn = var.iam_cluster_management_role
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type       = "cluster"
    namespaces = []
  }
}

#########################################
# EKS Admin Users (AmazonEKSAdminPolicy)
#########################################
resource "aws_eks_access_entry" "jhpark_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::651706741325:user/jhpark"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "jhpark_admin_assoc" {
  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::651706741325:user/jhpark"
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminPolicy"

  access_scope {
    type       = "cluster"
    namespaces = []
  }
}

resource "aws_eks_access_entry" "sotatek_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::651706741325:user/sotatek"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "sotatek_admin_assoc" {
  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::651706741325:user/sotatek"
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminPolicy"

  access_scope {
    type       = "cluster"
    namespaces = []
  }
}


#########################################
# Define node role common policies
#########################################

resource "aws_iam_role" "eks_node_role_common" {
  name = "${var.project}-EKS-NodeRole-Common"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = {
          Service = "ec2.amazonaws.com"
        },
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "worker_node" {
  role       = aws_iam_role.eks_node_role_common.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "cni" {
  role       = aws_iam_role.eks_node_role_common.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "ecr_readonly" {
  role       = aws_iam_role.eks_node_role_common.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "erc_pull_image" {
  role       = aws_iam_role.eks_node_role_common.name
  policy_arn = var.access_ecr_policy_arn
}

resource "aws_security_group_rule" "allow_internal_traffic" {
  description              = "Allow internal traffic from the public subnet"
  type                     = "ingress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = module.eks.cluster_security_group_id
  source_security_group_id = var.public_sg_id
}