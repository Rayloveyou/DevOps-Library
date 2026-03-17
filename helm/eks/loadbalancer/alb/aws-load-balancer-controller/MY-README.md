# AWS Load Balancer Controller (EKS)

Manages AWS ALB/NLB for Kubernetes Ingress resources.

- **Chart Version**: 1.13.4
- **App Version**: v2.13.4

## Prerequisites

Before installing, you must create IAM policy and IRSA role.

---

## Step 1: Create IAM Policy & Role

### Option A: Using AWS CLI (Manual)

```bash
# 1. Download IAM policy
curl -O https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.14.1/docs/install/iam_policy.json

# 2. Create IAM policy
aws iam create-policy \
    --policy-name AWSLoadBalancerControllerIAMPolicy \
    --policy-document file://iam_policy.json

# 3. Create IRSA service account (replace values)
eksctl create iamserviceaccount \
    --cluster=<cluster-name> \
    --namespace=kube-system \
    --name=aws-load-balancer-controller \
    --attach-policy-arn=arn:aws:iam::<AWS_ACCOUNT_ID>:policy/AWSLoadBalancerControllerIAMPolicy \
    --override-existing-serviceaccounts \
    --region <aws-region> \
    --approve
```

### Option B: Using Terraform (Recommended)

```hcl
# modules/eks/irsa.tf

# IAM Policy for ALB Controller
resource "aws_iam_policy" "alb_controller" {
  name        = "AWSLoadBalancerControllerIAMPolicy"
  description = "IAM policy for AWS Load Balancer Controller"
  policy      = file("${path.module}/policies/alb-controller-policy.json")
}

# IRSA Role
module "alb_controller_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "aws-load-balancer-controller-irsa"

  attach_load_balancer_controller_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:aws-load-balancer-controller"]
    }
  }
}

output "alb_controller_role_arn" {
  value = module.alb_controller_irsa.iam_role_arn
}
```

---

## Step 2: Install CRDs

```bash
helm install aws-load-balancer-controller-crds ../aws-load-balancer-controller-crds \
  -n kube-system
```

---

## Step 3: Install Controller

1. **Edit `overrides/values.yaml`**:
   - `clusterName`: Your EKS cluster name
   - `region`: Your AWS region
   - `vpcId`: Your VPC ID
   - `serviceAccount.annotations.eks.amazonaws.com/role-arn`: IRSA role ARN from Step 1

2. **Install**:
```bash
helm install aws-load-balancer-controller . \
  -n kube-system \
  -f overrides/values.yaml
```

---

## Step 4: Verify Installation

```bash
# Check deployment
kubectl get deployment -n kube-system aws-load-balancer-controller

# Check logs
kubectl logs -n kube-system deployment/aws-load-balancer-controller --tail=50
```

Expected output:
```
NAME                           READY   UP-TO-DATE   AVAILABLE   AGE
aws-load-balancer-controller   2/2     2            2           84s
```

---

## Usage Example

After installation, create Ingress with ALB:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-ingress
  annotations:
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
spec:
  ingressClassName: alb
  rules:
  - host: app.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: my-service
            port:
              number: 80
```

---

## Upgrade

```bash
# Upgrade CRDs first
wget https://raw.githubusercontent.com/aws/eks-charts/master/stable/aws-load-balancer-controller/crds/crds.yaml
kubectl apply -f crds.yaml

# Then upgrade controller
helm upgrade aws-load-balancer-controller . \
  -n kube-system \
  -f overrides/values.yaml
```

---

## Structure

```
aws-load-balancer-controller/
├── Chart.yaml
├── values.yaml          # Default - DO NOT EDIT
├── overrides/
│   └── values.yaml      # YOUR CUSTOMIZATIONS
├── crds/                # CRD definitions
└── templates/           # K8s resources
```

---

## References

- [AWS Load Balancer Controller Docs](https://kubernetes-sigs.github.io/aws-load-balancer-controller/)
- [EKS Charts GitHub](https://github.com/aws/eks-charts)
- [IAM Policy JSON](https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.14.1/docs/install/iam_policy.json)
