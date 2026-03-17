# AWS ECS + S3 + CloudFront + CI/CD Infrastructure

Terraform configuration cho complete AWS infrastructure với monolithic backend API (ECS Fargate) và static frontend (S3 + CloudFront), bao gồm automated CI/CD pipeline với GitHub.

## 📦 Infrastructure Components

### Core Infrastructure
- **VPC**: Custom VPC với public/private subnets, NAT Gateway, Internet Gateway
- **ECR**: Container registry cho Docker images
- **ECS Fargate**: Serverless container orchestration cho backend API
- **ALB**: Application Load Balancer (internet-facing) cho backend
- **S3**: Static website hosting cho frontend
- **CloudFront**: CDN với ACM certificate
- **Route53**: DNS management
- **ACM**: SSL/TLS certificates
- **Secrets Manager**: Secure secrets storage
- **IAM**: Roles cho ECS tasks với S3 access (optional)

### CI/CD Pipeline (Optional)
- **Lambda**: GitHub webhook handler
- **CodePipeline**: Automated deployment orchestration
- **CodeBuild**: Build Docker images & frontend assets
- **EventBridge**: Trigger pipelines từ S3 events
- **GitHub Integration**: Webhook cho auto-deploy khi push

## 🏗️ Architecture

```
┌─────────────┐
│   GitHub    │────► Webhook ────► Lambda ────► S3 Artifact
└─────────────┘                                      │
                                                     │
                                    EventBridge ◄────┘
                                         │
                    ┌────────────────────┴────────────────────┐
                    │                                         │
                    ▼                                         ▼
              CodePipeline (Backend)                  CodePipeline (Frontend)
                    │                                         │
         ┌──────────┼──────────┐                             │
         ▼          ▼          ▼                             ▼
      Source     Build      Deploy                         Build
         │          │          │                             │
         │          ▼          │                             ▼
         │        ECR          │                        S3 + CloudFront
         │          │          │
         │          └──────────┤
         │                     ▼
         │                  ECS Fargate
         │                     │
         └─────────────────────┴──────────► ALB
                                             │
                                             ▼
                                       api.domain.com
```

## 📖 Documentation

### Getting Started
- **[INFRASTRUCTURE-SETUP.md](docs/INFRASTRUCTURE-SETUP.md)**: Step-by-step setup guide (coming soon)
- **[example.tfvars](example.tfvars)**: Example variables configuration

### CI/CD Documentation
- **[CICD-ARCHITECTURE-GUIDE.md](docs/CICD-ARCHITECTURE-GUIDE.md)**: Complete CI/CD setup guide
  - Module explanations
  - Step-by-step configuration
  - Buildspec examples
  - IAM permissions
  - Troubleshooting
- **[CICD-FLOW-DIAGRAM.md](docs/CICD-FLOW-DIAGRAM.md)**: Visual flow diagrams
  - Overall architecture
  - Component interactions
  - Deployment process
  - Error handling

## 🚀 Quick Start

### Prerequisites

1. AWS CLI configured với credentials
2. Terraform >= 1.0
3. AWS account với appropriate permissions
4. (Optional) GitHub Personal Access Token cho CI/CD

### Basic Infrastructure Setup

```bash
# 1. Clone repository
cd terraform/aws/ecs-s3-cicd

# 2. Copy example variables
cp example.tfvars terraform.tfvars

# 3. Update terraform.tfvars với your values
vim terraform.tfvars

# 4. Initialize Terraform
terraform init

# 5. Review plan
terraform plan

# 6. Apply infrastructure
terraform apply
```

### With CI/CD Pipeline

```bash
# 1. Create GitHub Personal Access Token
# GitHub → Settings → Developer settings → PAT

# 2. Store token in Secrets Manager
aws secretsmanager create-secret \
  --name "github-token" \
  --secret-string '{"token":"ghp_xxxxx"}'

# 3. Uncomment CI/CD modules in main.tf
# - module "trigger_pipeline"
# - module "pipeline_backend"
# - module "pipeline_frontend" (optional)

# 4. Update variables with GitHub config
vim terraform.tfvars

# 5. Deploy
terraform init
terraform apply

# 6. Get webhook URL and secret
terraform output lambda_webhook_url
terraform output lambda_webhook_secret

# 7. Verify GitHub webhook created automatically
# GitHub repo → Settings → Webhooks
```

## 📝 Configuration

### Core Variables (terraform.tfvars)

```hcl
# Basic
name_prefix = "datnx-lab"
environment = "dev"
region      = "us-east-1"

# VPC
vpc_cidr         = "10.0.0.0/16"
public_subnets   = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnets  = ["10.0.3.0/24", "10.0.4.0/24"]

# Domain
route53_domain_name = "devops.sotatek.works"
domain_name         = "datnx.devops.sotatek.works"

# ECS
ecs_cluster_name    = "datnx-lab-cluster"
ecs_container_image = "123456789.dkr.ecr.us-east-1.amazonaws.com/api:latest"
ecs_container_port  = 5001

# Secrets
secrets_manager_name = "datnx-secret-api"
ecs_secret_keys      = ["MONGODB_URI"]
```

### CI/CD Variables (optional)

```hcl
# GitHub
github_organization      = "sotatek"
backend_repo_name        = "chartx-backend"
backend_branch           = "develop"
frontend_repo_name       = "chartx-frontend"
frontend_branch          = "develop"

# Enable pipelines
enable_backend_pipeline  = true
enable_frontend_pipeline = true
```

## 🎯 Modules Structure

```
modules/
├── vpc/                    # VPC với NAT, IGW, subnets
├── ecr/                    # Container registry
├── ecs/                    # ECS cluster + service + task definition
├── alb/                    # Application Load Balancer
├── s3/                     # Static website hosting bucket
├── cloudfront/             # CDN distribution
├── route53_alb/            # ALB DNS record
├── route53_cloudfront/     # CloudFront DNS record
├── acm/                    # SSL certificates
├── secret_manager/         # Secrets storage
├── iam-ecs/                # IAM roles cho ECS tasks
├── trigger_pipeline/       # Lambda + IAM + S3 artifact bucket
├── pipeline_ecs_be/        # CodePipeline cho backend
└── pipeline_s3&cf_fe/      # CodePipeline cho frontend
```

## 📊 Outputs

After `terraform apply`, you'll get:

### Infrastructure Outputs
```
vpc_id                      = "vpc-xxxxx"
alb_dns_name                = "alb-xxxxx.us-east-1.elb.amazonaws.com"
ecs_cluster_name            = "datnx-lab-cluster"
ecr_repository_url          = "123456789.dkr.ecr.us-east-1.amazonaws.com/api"
cloudfront_domain_name      = "d1234567890.cloudfront.net"
route53_record_fqdn         = "ui.datnx.devops.sotatek.works"
```

### CI/CD Outputs (if enabled)
```
lambda_webhook_url          = "https://xxxxx.lambda-url.us-east-1.on.aws"
lambda_webhook_secret       = "random-16-chars"
artifact_bucket_name        = "dev-datnx-codepipeline-bucket-abc12345"
backend_pipeline_name       = "dev-backend-api"
frontend_pipeline_name      = "dev-frontend-app"
```

## 🔒 Security Best Practices

1. **Secrets Management**: Không hardcode secrets trong code
   ```hcl
   ecs_secret_keys = ["MONGODB_URI", "JWT_SECRET"]
   # Values stored securely trong AWS Secrets Manager
   ```

2. **IAM Least Privilege**: S3 access cho ECS tasks là optional
   ```hcl
   iam_allow_s3_access = false  # Only enable if needed
   ```

3. **Network Security**:
   - ECS tasks trong private subnets (no public IP)
   - ALB trong public subnets (internet-facing)
   - Security groups restrict traffic giữa ALB ↔ ECS

4. **SSL/TLS**: ACM certificates cho HTTPS
   - ALB HTTPS listener
   - CloudFront custom SSL

## 💰 Cost Estimation

### Monthly Costs (us-east-1, ~720 hours/month)

**Infrastructure:**
- VPC: Free (NAT Gateway: ~$32/month)
- ECS Fargate (2 tasks, 0.25 vCPU, 0.5GB):
  - vCPU: 2 × 0.25 × $0.04048 × 720 = ~$14.57
  - Memory: 2 × 0.5 × $0.004445 × 720 = ~$3.20
- ALB: ~$16.20 (base) + minimal data processing
- S3: ~$0.023/GB storage + $0.0004/1000 GET
- CloudFront: ~$0.085/GB first 10TB + $0.01/10,000 requests
- Route53: $0.50/hosted zone
- Secrets Manager: $0.40/secret/month

**Total Infrastructure: ~$70-80/month**

**CI/CD (if enabled):**
- Lambda: Free tier (1M requests)
- CodeBuild: ~$0.005/minute × 5 mins/build = $0.025/build
- CodePipeline: $1/active pipeline/month
- S3 artifact storage: Minimal

**Total CI/CD: ~$2-3/month (với vài builds/day)**

**Grand Total: ~$72-83/month**

## 🐛 Troubleshooting

### Common Issues

1. **ACM Certificate validation timeout**
   - Check Route53 DNS records created
   - Wait 5-10 minutes cho propagation

2. **ECS tasks failed to start**
   - Check CloudWatch Logs: `/ecs/{cluster}/{service}`
   - Verify ECR image exists
   - Check secrets exist trong Secrets Manager

3. **ALB health check failing**
   - Verify `alb_health_check_path` matches your API
   - Check container port matches `ecs_container_port`

4. **Pipeline not triggering**
   - Verify GitHub webhook exists và active
   - Check Lambda CloudWatch Logs
   - Verify EventBridge rule enabled

### Debug Commands

```bash
# Check ECS task logs
aws logs tail /ecs/datnx-lab-cluster/datnx-lab-api-service --follow

# Check Lambda logs
aws logs tail /aws/lambda/dev-datnx-webhook-endpoint --follow

# Check CodeBuild logs
aws codebuild list-builds --project-name dev-datnx-backend-api
aws codebuild batch-get-builds --ids <build-id>

# Force new ECS deployment
aws ecs update-service \
  --cluster datnx-lab-cluster \
  --service datnx-lab-api-service \
  --force-new-deployment
```

## 🔄 Updating Infrastructure

### Update ECS Container Image

```bash
# Option 1: Manual update via Terraform
terraform apply -var='ecs_container_image=123.ecr.us-east-1.amazonaws.com/api:v2.0'

# Option 2: Via CI/CD (recommended)
git add .
git commit -m "feat: new feature"
git push origin main  # Automatically triggers pipeline
```

### Update Environment Variables

```bash
# 1. Update terraform.tfvars
ecs_environment_variables = {
  NODE_ENV    = "production"
  PORT        = "5001"
  NEW_VAR     = "new_value"
}

# 2. Apply changes
terraform apply

# 3. Force new deployment to pick up changes
terraform apply -var='force_new_deployment=true'
```

### Update Secrets

```bash
# Update secret value in AWS Secrets Manager
aws secretsmanager update-secret \
  --secret-id datnx-secret-api \
  --secret-string '{"MONGODB_URI":"new-value"}'

# Force new ECS deployment
aws ecs update-service \
  --cluster datnx-lab-cluster \
  --service datnx-lab-api-service \
  --force-new-deployment
```

## 🧹 Cleanup

```bash
# Destroy all resources
terraform destroy

# Notes:
# - S3 buckets với force_destroy=true will be deleted
# - ECR repositories với force_delete=true will be deleted
# - Secrets Manager có 7-day recovery window by default
```

## 📚 Further Reading

- [AWS ECS Best Practices](https://docs.aws.amazon.com/AmazonECS/latest/bestpracticesguide/)
- [AWS CodePipeline User Guide](https://docs.aws.amazon.com/codepipeline/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## 🤝 Contributing

When adding new modules or features:
1. Follow existing module structure
2. Add comprehensive variable descriptions
3. Update documentation
4. Test in non-production environment first

## 📄 License

Internal project - Sotatek DevOps Team
