#######################################
# IAM Role for Karpenter Controller (IRSA)
#######################################

data "aws_iam_policy_document" "karpenter_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(var.oidc_provider_url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(var.oidc_provider_url, "https://", "")}:sub"
      values = [
        "system:serviceaccount:${var.namespace}:${var.service_account_name}"
      ]
    }
  }
}


resource "aws_iam_policy" "karpenter_controller_policy" {
  name        = "${var.cluster_name}-karpenter-controller-full-policy"
  description = "Full policy for Karpenter controller IRSA, including EC2, IAM, SQS, EventBridge, EKS, pricing, SSM"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      # EC2 permissions
      {
        Effect   = "Allow",
        Action   = [
          "ec2:RunInstances",
          "ec2:CreateFleet",
          "ec2:TerminateInstances",
          "ec2:DescribeInstances",
          "ec2:DescribeLaunchTemplates",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSubnets",
          "ec2:DescribeVpcs",
          "ec2:DescribeImages",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeInstanceTypeOfferings",
         "ec2:DescribeSpotPriceHistory",
          "ec2:CreateLaunchTemplate",
          "ec2:CreateTags",
          "ec2:DeleteLaunchTemplate"
        ],
        Resource = "*"
      },

      # IAM PassRole + get/list instance profile
      {
        Effect   = "Allow",
        Action   = [
          "iam:PassRole",
          "iam:GetInstanceProfile",
          "iam:ListInstanceProfiles",
          "iam:CreateInstanceProfile",
          "iam:TagInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile"
        ],
        Resource = "*"
      },

      # SQS / EventBridge for interruptions
      {
        Effect   = "Allow",
        Action   = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
          "sqs:GetQueueUrl",
          "events:DescribeRule",
          "events:PutTargets",
          "events:RemoveTargets",
          "events:PutRule"
        ],
        Resource = "*"
      },

      # EKS describe cluster (detect cluster endpoint, CIDR)
      {
        Effect   = "Allow",
        Action   = [
          "eks:DescribeCluster"
        ],
        Resource = "*"
      },

      # Pricing API
      {
        Effect   = "Allow",
        Action   = [
          "pricing:GetProducts"
        ],
        Resource = "*"
      },

      # SSM for parameters (optional)
      {
        Effect   = "Allow",
        Action   = [
          "ssm:GetParameters"
        ],
        Resource = "*"
      }
    ]
  })
}


#IAM Role for Karpenter Controller
resource "aws_iam_role" "karpenter_controller" {
  name               = "${var.cluster_name}-karpenter-controller"
  assume_role_policy = data.aws_iam_policy_document.karpenter_assume_role.json
  tags               = var.tags
}

# Attach Karpenter Controller Policy
resource "aws_iam_role_policy_attachment" "controller_policy" {
  role       = aws_iam_role.karpenter_controller.name
  policy_arn = aws_iam_policy.karpenter_controller_policy.arn
  depends_on = [ aws_iam_role.karpenter_controller ]
}

#######################################
# IAM Role for Karpenter Node (IRSA)
#######################################
resource "aws_iam_role" "karpenter_node" {
  name = "${var.cluster_name}-karpenter-node"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

#Policy with 4 required policies (join cluster, pull image, cni, ssm debug)
resource "aws_iam_role_policy_attachment" "karpenter_node_policies" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  ])

  role       = aws_iam_role.karpenter_node.name
  policy_arn = each.value
}

#######################################
# SQS Queue for Karpenter Interruption Handling
#######################################

resource "aws_sqs_queue" "karpenter_interruption" {
  name = "${var.cluster_name}-karpenter-interruption"
  tags = var.tags
}

#######################################
# EventBridge Rules -> SQS (Interruption)
#######################################

resource "aws_cloudwatch_event_rule" "karpenter_interruption" {
  name = "${var.cluster_name}-karpenter-interruption"

  event_pattern = jsonencode({
    source = ["aws.ec2"]
    "detail-type" = [
      "EC2 Spot Instance Interruption Warning",
      "EC2 Instance Rebalance Recommendation",
      "EC2 Instance State-change Notification",
      "EC2 Instance Scheduled Change"
    ]
  })
}

resource "aws_cloudwatch_event_target" "karpenter_interruption" {
  rule = aws_cloudwatch_event_rule.karpenter_interruption.name
  arn  = aws_sqs_queue.karpenter_interruption.arn
}

resource "aws_sqs_queue_policy" "karpenter_interruption" {
  queue_url = aws_sqs_queue.karpenter_interruption.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "events.amazonaws.com"
      }
      Action   = "sqs:SendMessage"
      Resource = aws_sqs_queue.karpenter_interruption.arn
      Condition = {
        ArnEquals = {
          "aws:SourceArn" = aws_cloudwatch_event_rule.karpenter_interruption.arn
        }
      }
    }]
  })
}

resource "aws_eks_access_entry" "karpenter_node" {
  cluster_name  = var.cluster_name
  principal_arn = aws_iam_role.karpenter_node.arn
  type          = "EC2_LINUX"
}