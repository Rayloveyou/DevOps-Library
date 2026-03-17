

module "vpc" {
  source = "../../modules/vpc"

  name            = local.vpc_name
  cidr            = local.vpc_cidr
  azs             = local.azs
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets

  enable_nat_gateway     = true
  single_nat_gateway     = true
  enable_dns_hostnames   = true
  one_nat_gateway_per_az = false

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1" # for ALB
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
    "karpenter.sh/discovery"          = local.cluster_name #For Karpenter
  }

  tags = local.tags
}


locals {
  vpc_name        = "datnx-vpc-staging"
  vpc_cidr        = "10.0.0.0/16"
  azs             = ["us-east-1a", "us-east-1b", "us-east-1c"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets = ["10.0.16.0/24", "10.0.17.0/24", "10.0.18.0/24"]
  tags = {
    Environment : "staging"
    Terraform : "true"
    Project : "datnx-lab"
  }

  cluster_name = "datnx-eks-staging"

}




module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.15.1"

  name               = local.cluster_name
  kubernetes_version = "1.34"

  addons = {
    coredns = {}
    eks-pod-identity-agent = {
      before_compute = true
    }
    kube-proxy = {}
    vpc-cni = {
      before_compute = true
    }
  }

  endpoint_public_access = true

  enable_cluster_creator_admin_permissions = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # EKS Managed Node Group(s)
  eks_managed_node_groups = {
    # 1. System Node Group: Dành cho các core components (CoreDNS, CNI, Metrics Server...)
    system = {
      instance_types = ["t3.medium"]
      min_size       = 1
      max_size       = 3
      desired_size   = 1

      labels = {
        "role" = "system"
      }

      taints = {
        addons = {
          key    = "CriticalAddonsOnly"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      }

      tags = {
        "k8s.io/cluster-autoscaler/enabled"               = "true"
        "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
      }
    }

    # 2. Platform Node Group: Dành cho monitoring, logging, devops tools
    platform = {
      instance_types = ["t3.medium"]
      min_size       = 1
      max_size       = 3
      desired_size   = 1

      labels = {
        "role" = "platform"
      }

      taints = {
        dedicated = {
          key    = "dedicated"
          value  = "platform"
          effect = "NO_SCHEDULE"
        }
      }

      tags = {
        "k8s.io/cluster-autoscaler/enabled"               = "true"
        "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
      }
    }

    # 3. App Node Group: Dành cho business applications
    app = {
      instance_types = ["t3.medium"]
      min_size       = 1
      max_size       = 10
      desired_size   = 1

      labels = {
        "role" = "app"
      }

      taints = {
        dedicated = {
          key    = "dedicated"
          value  = "app"
          effect = "NO_SCHEDULE"
        }
      }

      tags = {
        "k8s.io/cluster-autoscaler/enabled"               = "true"
        "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
      }
    }
  }

  node_security_group_tags = {
    # tag cho SG karpenter/CA discovery nếu cần
    "karpenter.sh/discovery" = local.cluster_name
  }


}

module "irsa_karpenter" {
  source       = "../../modules/iam/irsa-karpenter"
  cluster_name = module.eks.cluster_name
  # OIDC dể controller xác thực với AWS để verify JWT (tạo node, gắn iam role cho node, pick instance,..)
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.cluster_oidc_issuer_url

  namespace            = "karpenter"
  service_account_name = "karpenter"

  tags = local.tags
}

module "irsa_ca" {
  source = "../../modules/iam/irsa-ca"

  cluster_name         = module.eks.cluster_name
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.cluster_oidc_issuer_url
  namespace            = "kube-system"
  service_account_name = "cluster-autoscaler"
  tags                 = local.tags
}



module "irsa_alb" {
  source = "../../modules/iam/irsa-alb"

  cluster_name         = module.eks.cluster_name
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.cluster_oidc_issuer_url
  namespace            = "kube-system"
  service_account_name = "aws-load-balancer-controller"
  tags                 = local.tags
}

module "ecr" {
  source   = "../../modules/ecr"
  for_each = toset(["datnx-ui", "datnx-api"])
  name     = each.value
  tags     = local.tags
}

data "aws_route53_zone" "this" {
  name = "devops.sotatek.works"
}

module "acm" {
  source = "../../modules/acm"

  domain_name    = "datnx.devops.sotatek.works"
  hosted_zone_id = data.aws_route53_zone.this.zone_id

  subject_alternative_names = [
    "ui.datnx.devops.sotatek.works",
    "api.datnx.devops.sotatek.works",
    "*.datnx.devops.sotatek.works"
  ]

  providers = {
    aws = aws.us_east_1
  }
}

module "route53_alb" {
  source = "../../modules/route53"

  hosted_zone_id  = data.aws_route53_zone.this.zone_id
  record_name     = "*.datnx.devops.sotatek.works"
  target_dns_name = "k8s-staging-ui-09f38abfe1-1489905673.us-east-1.elb.amazonaws.com"
  target_zone_id  = "Z35SXDOTRQ7X7K"
}

module "secret_manager" {
  source = "../../modules/secret_manager"

  for_each = toset(["datnx-api"])
  name     = each.value

  secret_string = jsonencode({
    Terraform = "true"
  })

  tags = local.tags
}

module "irsa_eso" {
  source = "../../modules/iam/irsa-eso"

  cluster_name         = module.eks.cluster_name
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.cluster_oidc_issuer_url
  namespace            = "external-secrets"
  service_account_name = "external-secrets"
  tags                 = local.tags
}
