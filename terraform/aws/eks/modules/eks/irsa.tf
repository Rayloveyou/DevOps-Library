module "vpc_cni_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  version = "6.2.1"

  name                  = "AmazonEKSVPCCNIRole"
  attach_vpc_cni_policy = true
  vpc_cni_enable_ipv4   = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:aws-node"]
    }
  }

  tags = {
    Project = var.project
    Name    = "AmazonEKSVPCCNIRole"
  }

  depends_on = [
    module.eks
  ]
}

resource "aws_iam_policy" "cluster_autoscaler_write" {
  name        = "ClusterAutoscalerWritePolicy"
  description = "Write permissions for Cluster Autoscaler"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "autoscaling:SetDesiredCapacity",
          "autoscaling:TerminateInstanceInAutoScalingGroup"
        ]
        Resource = "*"
      }
    ]
  })
}

module "cluster_autoscaler_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  version = "6.2.1"

  name                             = "AmazonEKSClusterAutoscalerRole"
  attach_cluster_autoscaler_policy = true
  cluster_autoscaler_cluster_names = [module.eks.cluster_name]

  policies = {
    cluster_autoscaler_write = aws_iam_policy.cluster_autoscaler_write.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:cluster-autoscaler"]
    }
  }

  tags = {
    Project = var.project
    Name    = "AmazonEKSClusterAutoscalerRole"
  }
}

module "ebs_csi_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  version = "6.2.1"

  name = "ebs-csi-irsa"

  attach_ebs_csi_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }
}

module "aws_lb_controller_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  version = "6.2.1"

  name = "aws-load-balancer-controller-irsa"

  attach_load_balancer_controller_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["ingress-master:aws-load-balancer-controller"]
    }
  }
}

resource "aws_iam_role" "vault_role" {
  name = "VaultAgentRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = module.eks.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${replace(module.eks.cluster_oidc_issuer_url, "https://", "")}:sub" = "system:serviceaccount:security:vault-server"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "vault_kms_attach" {
  role       = aws_iam_role.vault_role.name
  policy_arn = var.access_kms_policy_arn
}

resource "aws_iam_role" "runner_role" {
  name = "GithubRunnerRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = module.eks.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${replace(module.eks.cluster_oidc_issuer_url, "https://", "")}:sub" = "system:serviceaccount:runner:gha-runner"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecr_push_image_attach" {
  role       = aws_iam_role.runner_role.name
  policy_arn = var.access_ecr_policy_arn
}

resource "aws_iam_role_policy_attachment" "sync_object_s3" {
  role       = aws_iam_role.runner_role.name
  policy_arn = var.s3_deploy_policy_arn
}

resource "aws_iam_role_policy" "allow_runner_assume" {
  name = "AllowRunnerAssumePolicy"
  role = aws_iam_role.runner_role.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
          Effect = "Allow"
          Action = "sts:TagSession"
          Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role" "argocd_check_image" {
  name = "ArgocdImageUpdaterRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = module.eks.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${replace(module.eks.cluster_oidc_issuer_url, "https://", "")}:sub" = "system:serviceaccount:argocd:argocd-image-updater"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "argocd_check_image_attach" {
  role       = aws_iam_role.argocd_check_image.name
  policy_arn = var.access_ecr_policy_arn
}

resource "aws_iam_role_policy" "allow_argocd_assume" {
  name = "AllowRunnerAssumePolicy"
  role = aws_iam_role.argocd_check_image.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:TagSession"
        Resource = "*"
      }
    ]
  })
}
