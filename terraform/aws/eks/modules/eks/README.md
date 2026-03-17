# EKS Module

Tạo Amazon Elastic Kubernetes Service cluster với Karpenter autoscaling và các IRSA roles.

## Resources tạo ra

### EKS Cluster
- Managed Kubernetes cluster (sử dụng terraform-aws-modules/eks)
- Private & public endpoint access
- CloudWatch logging (api, audit, authenticator, controllerManager, scheduler)
- IRSA (IAM Roles for Service Accounts) enabled

### Karpenter Setup
- Controller IRSA role
- Node IAM role với các policies cần thiết
- Instance profile cho node provisioning
- EKS access entry cho node registration

### IRSA Roles
- Cluster Autoscaler
- AWS Load Balancer Controller

### Security Group Rules
- Traffic từ public subnet
- Traffic từ ALB
- Traffic giữa control plane và nodes

## Cấu hình mặc định

| Setting | Value |
|---------|-------|
| Kubernetes Version | 1.33 |
| Authentication Mode | API |
| Log Retention | 7 days |
| Endpoint Access | Public + Private |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `eks_cluster_version` | string | Kubernetes version |
| `vpc_id` | string | VPC ID |
| `vpc_private_subnets` | list(string) | Private subnet IDs |
| `admin_cidrs` | list(string) | CIDRs cho public API access |
| `ssh_key` | string | SSH key name cho nodes |
| `iam_cluster_management_role` | string | IAM role ARN để quản lý cluster |
| `private_sg_id` | string | Private security group ID |
| `public_sg_id` | string | Public security group ID |
| `alb_sg_id` | string | ALB security group ID |
| `access_kms_policy_arn` | string | KMS access policy ARN |
| `access_ecr_policy_arn` | string | ECR access policy ARN |
| `s3_deploy_policy_arn` | string | S3 deploy policy ARN |

## Outputs

| Name | Mô tả |
|------|-------|
| `cluster_endpoint` | EKS API server endpoint |
| `cluster_certificate_authority_data` | Base64 CA certificate |
| `cluster_id` | EKS cluster ID |
| `cluster_name` | EKS cluster name |
| `cluster_security_group_id` | Cluster security group ID |
| `node_security_group_id` | Node security group ID |
| `cluster_autoscaler_role_arn` | Cluster Autoscaler IRSA role |
| `load_balancer_controller_role_arn` | ALB Controller IRSA role |
| `node_profile_arn` | Node instance profile ARN |
| `karpenter_controller_role_arn` | Karpenter controller role ARN |
| `karpenter_node_role_arn` | Karpenter node role ARN |
| `karpenter_instance_profile_name` | Karpenter instance profile name |

## Karpenter IAM Permissions

### Controller Role
- EC2: CreateFleet, CreateLaunchTemplate, RunInstances, TerminateInstances, DescribeInstances, ...
- SSM: GetParameter (AMI discovery)
- Pricing: GetProducts (cost optimization)
- IAM: PassRole, CreateInstanceProfile, AddRoleToInstanceProfile, ...
- EKS: DescribeCluster
- SQS: ReceiveMessage, DeleteMessage (interruption handling)

### Node Role
- AmazonEKSWorkerNodePolicy
- AmazonEKS_CNI_Policy
- AmazonEC2ContainerRegistryReadOnly
- AmazonSSMManagedInstanceCore
- Custom ECR và KMS policies

## Sau khi triển khai

### 1. Cài đặt Karpenter

```bash
helm upgrade --install karpenter oci://public.ecr.aws/karpenter/karpenter \
  --namespace karpenter --create-namespace \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=$(terraform output -raw karpenter_controller_role_arn) \
  --set settings.clusterName=Onedns-cluster \
  --set settings.clusterEndpoint=$(terraform output -raw cluster_endpoint)
```

### 2. Tạo NodePool

```yaml
apiVersion: karpenter.sh/v1
kind: NodePool
metadata:
  name: default
spec:
  template:
    spec:
      nodeClassRef:
        group: karpenter.k8s.aws
        kind: EC2NodeClass
        name: default
      requirements:
        - key: kubernetes.io/arch
          operator: In
          values: ["amd64"]
        - key: karpenter.sh/capacity-type
          operator: In
          values: ["spot", "on-demand"]
```

### 3. Cài đặt ALB Controller

```bash
helm upgrade --install aws-load-balancer-controller \
  eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=Onedns-cluster \
  --set serviceAccount.annotations."eks\.amazonaws\.com/role-arn"=$(terraform output -raw load_balancer_controller_role_arn)
```

## Lưu ý

### Karpenter Discovery Tags
Security groups và subnets được gắn tag `karpenter.sh/discovery = <cluster_name>` để Karpenter tìm được resources khi provision nodes.

### EKS Access Entry
Module tự động tạo EKS access entry cho Karpenter node role với type `EC2_LINUX`.

### Chi phí
- EKS Control Plane: ~$72/tháng
- Nodes: Tùy thuộc instance types (Karpenter sẽ chọn optimal)
