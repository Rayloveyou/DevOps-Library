# ArgoCD Image Updater - EKS

Automatic container image update tool for ArgoCD on Amazon EKS.

## Source

- **Chart**: argocd-image-updater
- **Version**: 0.12.3
- **App Version**: v0.16.0
- **Repository**: https://argoproj.github.io/argo-helm

## Structure

```
argocd-image-updater/
├── Chart.yaml
├── templates/
├── values.yaml          # Default values
└── overrides/
    └── values.yaml      # Custom values for EKS + ECR
```

## Prerequisites

### 1. IRSA Role for ECR Access

ArgoCD Image Updater needs permissions to:
- Pull images from ECR (to check for new versions)
- Describe ECR repositories

#### Using AWS CLI

```bash
# Create IAM policy
cat <<EOF > image-updater-policy.json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ecr:GetAuthorizationToken",
                "ecr:BatchCheckLayerAvailability",
                "ecr:GetDownloadUrlForLayer",
                "ecr:GetRepositoryPolicy",
                "ecr:DescribeRepositories",
                "ecr:ListImages",
                "ecr:DescribeImages",
                "ecr:BatchGetImage",
                "ecr:GetLifecyclePolicy",
                "ecr:GetLifecyclePolicyPreview",
                "ecr:ListTagsForResource",
                "ecr:DescribeImageScanFindings"
            ],
            "Resource": "*"
        }
    ]
}
EOF

aws iam create-policy \
    --policy-name ArgocdImageUpdaterPolicy \
    --policy-document file://image-updater-policy.json

# Create IRSA role
eksctl create iamserviceaccount \
    --cluster=my-cluster \
    --namespace=argocd \
    --name=argocd-image-updater \
    --attach-policy-arn=arn:aws:iam::123456789012:policy/ArgocdImageUpdaterPolicy \
    --approve \
    --override-existing-serviceaccounts
```

#### Using Terraform

```hcl
module "argocd_image_updater_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "ArgocdImageUpdaterRole"

  role_policy_arns = {
    policy = aws_iam_policy.argocd_image_updater.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["argocd:argocd-image-updater"]
    }
  }
}

resource "aws_iam_policy" "argocd_image_updater" {
  name = "ArgocdImageUpdaterPolicy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:GetRepositoryPolicy",
          "ecr:DescribeRepositories",
          "ecr:ListImages",
          "ecr:DescribeImages",
          "ecr:BatchGetImage",
          "ecr:GetLifecyclePolicy",
          "ecr:GetLifecyclePolicyPreview",
          "ecr:ListTagsForResource",
          "ecr:DescribeImageScanFindings"
        ]
        Resource = "*"
      }
    ]
  })
}
```

### 2. ArgoCD Must Be Installed

Image Updater requires ArgoCD to be running in the cluster.

## Installation

```bash
# Navigate to chart directory
cd helm-charts/eks/gitops/argocd-image-updater

# Install with custom values
helm install argocd-image-updater . \
    -n argocd \
    -f overrides/values.yaml

# Or upgrade existing installation
helm upgrade --install argocd-image-updater . \
    -n argocd \
    -f overrides/values.yaml
```

## Post-Installation Verification

```bash
# Check pod status
kubectl get pods -n argocd -l app.kubernetes.io/name=argocd-image-updater

# Check logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-image-updater -f

# Verify ECR authentication
kubectl exec -n argocd deployment/argocd-image-updater -- \
    /scripts/ecr-login.sh
```

## Usage

### Annotating ArgoCD Applications

To enable automatic image updates, add annotations to your ArgoCD Application:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
  annotations:
    # Image list - format: <alias>=<image_path>
    argocd-image-updater.argoproj.io/image-list: myapp=123456789012.dkr.ecr.ap-northeast-2.amazonaws.com/my-app

    # Update strategy: semver, latest, digest, name
    argocd-image-updater.argoproj.io/myapp.update-strategy: semver

    # Constraint (optional) - limit to specific versions
    argocd-image-updater.argoproj.io/myapp.allow-tags: "regexp:^v[0-9]+\\.[0-9]+\\.[0-9]+$"

    # Write back method: git or argocd
    argocd-image-updater.argoproj.io/write-back-method: git
spec:
  # ... your application spec
```

### Update Strategies

| Strategy | Description |
|----------|-------------|
| `semver` | Update to latest semantic version |
| `latest` | Update to most recently built image |
| `digest` | Update when digest changes (same tag) |
| `name` | Update to lexicographically latest tag |

### Write-Back Methods

| Method | Description |
|--------|-------------|
| `argocd` | Update image in ArgoCD directly (no Git commit) |
| `git` | Commit updated image tag to Git repository |

## Customization

| Parameter | Description | Default |
|-----------|-------------|---------|
| `serviceAccount.annotations` | IRSA role ARN | - |
| `extraEnv[].AWS_REGION` | AWS region for ECR | `ap-northeast-2` |
| `config.registries[].api_url` | ECR registry URL | - |
| `config.registries[].prefix` | ECR prefix | - |
| `authScripts.enabled` | Enable ECR auth script | `true` |
| `metrics.enabled` | Enable Prometheus metrics | `false` |

## Troubleshooting

### Image Updater Not Detecting Changes

```bash
# Check application annotations
kubectl get application my-app -n argocd -o yaml | grep argocd-image-updater

# Force immediate check
kubectl logs -n argocd deployment/argocd-image-updater --tail=100
```

### ECR Authentication Errors

```bash
# Test IRSA is working
kubectl exec -n argocd deployment/argocd-image-updater -- \
    aws sts get-caller-identity

# Test ECR login
kubectl exec -n argocd deployment/argocd-image-updater -- \
    aws ecr get-login-password --region ap-northeast-2
```

### Permission Denied

Ensure the IRSA role has correct trust policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::123456789012:oidc-provider/oidc.eks.ap-northeast-2.amazonaws.com/id/EXAMPLED539D4633E53DE1B71EXAMPLE"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "oidc.eks.ap-northeast-2.amazonaws.com/id/EXAMPLED539D4633E53DE1B71EXAMPLE:sub": "system:serviceaccount:argocd:argocd-image-updater"
        }
      }
    }
  ]
}
```

## Upgrade

```bash
# Pull latest chart (if using remote)
helm repo update

# Upgrade
helm upgrade argocd-image-updater . \
    -n argocd \
    -f overrides/values.yaml
```

## Uninstall

```bash
helm uninstall argocd-image-updater -n argocd
```
