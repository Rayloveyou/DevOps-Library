##################################
# To get the latest version of the addons, run the following command:
# Replace <ADDONS_NAME> with the name of the addon (e.g., vpc-cni, kube-proxy, coredns)
# Replace <REGION> with your AWS region (e.g., us-west-2)
#
# aws eks describe-addon-versions \
# --kubernetes-version 1.33 \
# --addon-name <ADDONS_NAME> \
# --query 'addons[].addonVersions[].addonVersion' \
# --output text \
# --region <REGION> \
###################################

resource "aws_eks_addon" "vpc_cni" {
  cluster_name             = module.eks.cluster_name
  addon_name               = "vpc-cni"
  addon_version            = "v1.20.1-eksbuild.3"
  service_account_role_arn = module.vpc_cni_irsa.arn

  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [module.vpc_cni_irsa, module.eks]

  lifecycle {
    ignore_changes = [
      service_account_role_arn,
      tags,
    ]
  }
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "kube-proxy"
  addon_version = "v1.33.3-eksbuild.6"

  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [module.eks]
}

resource "aws_eks_addon" "core_dns" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "coredns"
  addon_version = "v1.12.3-eksbuild.1"

  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [module.eks]
}

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "aws-ebs-csi-driver"
  addon_version = "v1.51.0-eksbuild.1"

  service_account_role_arn    = module.ebs_csi_irsa.arn
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [module.ebs_csi_irsa, module.eks]

  lifecycle {
    ignore_changes = [
      service_account_role_arn,
      tags,
    ]
  }
}