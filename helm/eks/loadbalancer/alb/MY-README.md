# AWS Load Balancer Controller - EKS

AWS Load Balancer Controller for provisioning ALB/NLB on Amazon EKS.

## Structure

```
alb/
├── aws-load-balancer-controller/      # Main controller chart
│   ├── Chart.yaml
│   ├── templates/
│   ├── crds/
│   ├── values.yaml
│   └── overrides/values.yaml
```

## Source

- **Chart**: aws-load-balancer-controller
- **Version**: 1.13.4
- **App Version**: v2.13.4
- **Repository**: https://aws.github.io/eks-charts

## Prerequisites

### 1. IRSA Role

```bash
# Create IAM policy
curl -o iam_policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/main/docs/install/iam_policy.json

aws iam create-policy \
    --policy-name AWSLoadBalancerControllerIAMPolicy \
    --policy-document file://iam_policy.json

# Create IRSA
eksctl create iamserviceaccount \
    --cluster=my-cluster \
    --namespace=kube-system \
    --name=aws-load-balancer-controller \
    --attach-policy-arn=arn:aws:iam::123456789012:policy/AWSLoadBalancerControllerIAMPolicy \
    --approve
```

## Installation

```bash
# Step 1: Install CRDs
kubectl apply -k aws-load-balancer-controller-crds/

# Step 2: Install controller
helm install aws-load-balancer-controller ./aws-load-balancer-controller \
    -n kube-system \
    -f aws-load-balancer-controller/overrides/values.yaml
```

## Usage

This controller is required for:

- **nginx/** folder: Provisions NLB for ingress-nginx
- **kong-gateway/** folder: Provisions NLB for Kong Gateway
- ALB Ingress: When using ALB mode with any ingress controller

## Verify Installation

```bash
kubectl get deployment -n kube-system aws-load-balancer-controller
kubectl get pods -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller
```
