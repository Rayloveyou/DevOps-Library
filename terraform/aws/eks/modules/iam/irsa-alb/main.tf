# =========================
# main.tf - Module IRSA ALB
# =========================

# Create IAM Policy
resource "aws_iam_policy" "alb_policy" {
  name        = "${var.cluster_name}-AWSLoadBalancerControllerIAMPolicy"
  description = "IAM policy for ALB Controller IRSA"
  policy      = file("${path.module}/iam_policy.json")
  tags        = var.tags
}

# Create IAM Role
data "aws_iam_policy_document" "alb_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]  # ARN OIDC provider cluster
    }

    # WebIdentity audience
    condition {
      test     = "StringEquals"
      variable = "${replace(var.oidc_provider_url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Chỉ service account mới assume
    condition {
      test     = "StringEquals"
      variable = "${replace(var.oidc_provider_url, "https://", "")}:sub"
      values   = ["system:serviceaccount:${var.namespace}:${var.service_account_name}"]
    }
  }
}

resource "aws_iam_role" "alb" {
  name               = "${var.cluster_name}-AWSLoadBalancerControllerRole"
  assume_role_policy = data.aws_iam_policy_document.alb_assume_role.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "alb_policy" {
  role       = aws_iam_role.alb.name
  policy_arn = aws_iam_policy.alb_policy.arn
}

