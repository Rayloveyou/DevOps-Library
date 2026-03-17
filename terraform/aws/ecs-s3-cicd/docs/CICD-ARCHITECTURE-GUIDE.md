# CI/CD Architecture Guide với GitHub và AWS CodePipeline

## 🎯 Tổng Quan Kiến Trúc

Dự án này sử dụng kiến trúc CI/CD tự động với GitHub làm source control và AWS CodePipeline để build + deploy lên ECS Fargate.

### Luồng Hoạt Động (Workflow)

```
GitHub Push → GitHub Webhook → Lambda Function → S3 Artifact Bucket
→ EventBridge → CodePipeline → CodeBuild → ECR → ECS Deployment
```

## 📦 Các Module CI/CD

### 1. **trigger_pipeline** Module
**Mục đích**: Tạo infrastructure để trigger pipeline từ GitHub

**Thành phần**:
- **S3 Bucket** (artifact storage): Lưu source code từ GitHub
- **Lambda Function**: Nhận webhook từ GitHub, download source, upload lên S3
- **IAM Roles**:
  - `lambda_role`: Cho phép Lambda ghi vào S3
  - `pipeline_role`: Cho phép CodePipeline đọc S3, trigger CodeBuild
  - `codebuild_role`: Cho phép CodeBuild build image, push lên ECR, ghi logs
  - `event_role`: Cho phép EventBridge trigger CodePipeline
- **EventBridge Rule**: Tự động trigger CodePipeline khi có file mới trong S3

### 2. **pipeline_ecs_be** Module
**Mục đích**: Backend API pipeline (build Docker → push ECR → deploy ECS)

**Stages**:
1. **Source Stage**: Lấy code từ S3 bucket (đã upload bởi Lambda)
2. **Build Stage**: CodeBuild build Docker image, push lên ECR
3. **Deploy Stage**: Deploy image mới lên ECS Service

**Yêu cầu**:
- `buildspec.yml`: File định nghĩa build instructions
- Dockerfile trong repo

### 3. **pipeline_s3&cf_fe** Module
**Mục đích**: Frontend pipeline (build assets → deploy S3 → invalidate CloudFront)

**Stages**:
1. **Source Stage**: Lấy code từ S3 bucket
2. **Build Stage**: CodeBuild build frontend (npm/yarn build)

**Không có Deploy Stage vì CodeBuild đã tự upload lên S3 và invalidate CloudFront trong buildspec**

---

## 🔧 Cấu Hình Từng Bước

### Step 1: Tạo GitHub Personal Access Token

**Tại sao cần**: Lambda function cần token để download source code từ private repo

1. Vào GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic)
2. Generate new token với quyền:
   - `repo` (full control)
   - `admin:repo_hook` (để tạo webhook)
3. Lưu token vào AWS Secrets Manager:

```bash
aws secretsmanager create-secret \
  --name "github-token" \
  --secret-string '{"token":"ghp_xxxxxxxxxxxxx"}'
```

### Step 2: Khai Báo Module trigger_pipeline

**File**: `main.tf`

```hcl
module "trigger_pipeline" {
  source = "./modules/trigger_pipeline"

  project    = var.name_prefix
  env        = var.environment
  region     = data.aws_region.current.id
  account_id = data.aws_caller_identity.current.account_id

  tags = var.tags
}
```

**Giải thích**:
- Tạo S3 bucket với tên random: `{env}-{project}-codepipeline-bucket-{random}`
- Tạo Lambda function với Python 3.9 runtime
- Lambda URL được generate tự động (dùng cho GitHub webhook)
- Secret key tự động generate (verify webhook từ GitHub)

### Step 3: Khai Báo Backend Pipeline

**File**: `main.tf`

```hcl
module "pipeline_backend" {
  source = "./modules/pipeline_ecs_be"

  # Git config
  organization = "your-github-org"        # GitHub org/username
  gitRepo      = "backend-api"            # Repo name
  gitBranch    = "main"                   # Branch to deploy

  # Project info
  project = var.name_prefix
  env     = var.environment

  # IAM roles (từ trigger_pipeline module)
  codepipelineRoleArn        = module.trigger_pipeline.codepipeline_role_arn
  codebuildRoleArn           = module.trigger_pipeline.codebuild_role_arn
  event_role_codepipeline_arn = module.trigger_pipeline.event_role_arn

  # S3 artifact bucket
  bucketName = module.trigger_pipeline.artifact_bucket_name

  # ECS config
  ClusterName = module.ecs.cluster_name
  serviceName = module.ecs.service_name
  ecs_services = {
    backend-api = {
      cluster = module.ecs.cluster_name
      service = module.ecs.service_name
    }
  }

  # CodeBuild config
  codebuild_image        = "aws/codebuild/standard:7.0"
  codebuild_compute_type = "BUILD_GENERAL1_SMALL"
  buildspec_file         = "${path.module}/buildspecs/buildspec-backend.yml"

  # Buildspec environment variables
  buildspec_variables = [
    {
      key   = "AWS_ACCOUNT_ID"
      value = data.aws_caller_identity.current.account_id
    },
    {
      key   = "ECR_REPO_URL"
      value = module.ecr_api.repository_url
    },
    {
      key   = "IMAGE_TAG"
      value = "latest"
    },
    {
      key   = "CONTAINER_NAME"
      value = var.ecs_container_name
    }
  ]

  # VPC config (nếu CodeBuild cần access private resources)
  enable_vpc_config_codebuild = false
  vpc_id                      = ""
  codebuild_subnets           = []

  # GitHub webhook
  github_webhook = true
  lambda_endpoint = module.trigger_pipeline.lambda_url
  lambda_secret   = module.trigger_pipeline.lambda_secret
}
```

### Step 4: Khai Báo Frontend Pipeline (Optional)

**File**: `main.tf`

```hcl
module "pipeline_frontend" {
  source = "./modules/pipeline_s3&cf_fe"

  # Git config
  organization = "your-github-org"
  gitRepo      = "frontend-app"
  gitBranch    = "main"

  # Project info
  project = var.name_prefix
  env     = var.environment

  # IAM roles
  codepipelineRoleArn        = module.trigger_pipeline.codepipeline_role_arn
  codebuildRoleArn           = module.trigger_pipeline.codebuild_role_arn
  event_role_codepipeline_arn = module.trigger_pipeline.event_role_arn

  # S3 artifact bucket
  bucketName = module.trigger_pipeline.artifact_bucket_name

  # CodeBuild config
  codebuild_image        = "aws/codebuild/standard:7.0"
  codebuild_compute_type = "BUILD_GENERAL1_SMALL"
  buildspec_file         = "${path.module}/buildspecs/buildspec-frontend.yml"

  # Buildspec variables
  buildspec_variables = [
    {
      key   = "S3_BUCKET"
      value = module.s3_static_web.bucket
    },
    {
      key   = "CLOUDFRONT_DISTRIBUTION_ID"
      value = module.cloudfront_static_web.distribution_id
    }
  ]

  # GitHub webhook
  github_webhook = true
  lambda_endpoint = module.trigger_pipeline.lambda_url
  lambda_secret   = module.trigger_pipeline.lambda_secret
}
```

### Step 5: Tạo Buildspec Files

#### Backend Buildspec

**File**: `buildspecs/buildspec-backend.yml`

```yaml
version: 0.2

phases:
  pre_build:
    commands:
      - echo Logging in to Amazon ECR...
      - aws ecr get-login-password --region $AWS_DEFAULT_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com
      - COMMIT_HASH=$(echo $CODEBUILD_RESOLVED_SOURCE_VERSION | cut -c 1-7)
      - IMAGE_TAG=${IMAGE_TAG:-$COMMIT_HASH}

  build:
    commands:
      - echo Build started on `date`
      - echo Building the Docker image...
      - docker build -t $ECR_REPO_URL:$IMAGE_TAG .
      - docker tag $ECR_REPO_URL:$IMAGE_TAG $ECR_REPO_URL:latest

  post_build:
    commands:
      - echo Build completed on `date`
      - echo Pushing the Docker images...
      - docker push $ECR_REPO_URL:$IMAGE_TAG
      - docker push $ECR_REPO_URL:latest
      - echo Creating imagedefinitions.json for ECS deployment...
      - printf '[{"name":"%s","imageUri":"%s"}]' $CONTAINER_NAME $ECR_REPO_URL:$IMAGE_TAG > working_dir/artifact.json

artifacts:
  files:
    - working_dir/artifact.json
```

**Giải thích**:
- `pre_build`: Login vào ECR, lấy commit hash làm image tag
- `build`: Build Docker image với tag = commit hash + latest
- `post_build`: Push image lên ECR, tạo `artifact.json` cho ECS deploy
- `artifacts`: File `artifact.json` chứa thông tin image mới để ECS update

#### Frontend Buildspec

**File**: `buildspecs/buildspec-frontend.yml`

```yaml
version: 0.2

phases:
  install:
    runtime-versions:
      nodejs: 20
    commands:
      - echo Installing dependencies...
      - npm ci

  build:
    commands:
      - echo Build started on `date`
      - npm run build
      - echo Build completed on `date`

  post_build:
    commands:
      - echo Syncing to S3...
      - aws s3 sync dist/ s3://$S3_BUCKET/ --delete
      - echo Invalidating CloudFront cache...
      - aws cloudfront create-invalidation --distribution-id $CLOUDFRONT_DISTRIBUTION_ID --paths "/*"

artifacts:
  files:
    - '**/*'
  base-directory: dist
```

**Giải thích**:
- `install`: Cài dependencies với `npm ci` (faster + deterministic)
- `build`: Build frontend (React/Vue/Angular)
- `post_build`: Upload build files lên S3, invalidate CloudFront cache

---

## 🚀 Deployment Workflow

### Khi Developer Push Code Lên GitHub

1. **GitHub Webhook Triggered**
   - GitHub gửi webhook POST request đến Lambda URL
   - Payload chứa: repo name, branch, commit hash

2. **Lambda Function Xử Lý**
   ```python
   # Lambda downloads source code từ GitHub
   # Upload lên S3 với key: {org}/{repo}/{branch}/metadata.zip
   # Format: sotatek/backend-api/main/metadata.zip
   ```

3. **EventBridge Detect S3 Event**
   - EventBridge rule monitor S3 bucket
   - Khi có file mới match prefix `{org}/{repo}/{branch}`, trigger CodePipeline

4. **CodePipeline Starts**
   - **Source Stage**: Download `metadata.zip` từ S3
   - **Build Stage**: CodeBuild chạy buildspec
   - **Deploy Stage** (Backend only): ECS update service với image mới

### Luồng Build Backend

```
CodeBuild starts
  → Read buildspec-backend.yml
  → Login ECR
  → docker build -t image:commit-hash
  → docker push to ECR
  → Create artifact.json
  → ECS Deploy Stage reads artifact.json
  → ECS update service with new image
  → Rolling update (zero-downtime)
```

### Luồng Build Frontend

```
CodeBuild starts
  → Read buildspec-frontend.yml
  → npm ci
  → npm run build
  → aws s3 sync dist/ to S3
  → CloudFront invalidation
  → Users see new version
```

---

## 🔐 IAM Roles & Permissions

### Lambda Role
```json
{
  "s3:*": "Bucket artifact only",
  "logs:*": "CloudWatch Logs"
}
```

### CodePipeline Role
```json
{
  "s3:Get/Put": "Artifact bucket",
  "codebuild:StartBuild": "Trigger CodeBuild",
  "codedeploy:*": "Trigger CodeDeploy",
  "*": "All (có thể tighten)"
}
```

### CodeBuild Role
```json
{
  "logs:*": "CloudWatch Logs",
  "ssm:*": "Parameter Store",
  "secretsmanager:*": "Secrets Manager",
  "ecr:*": "Push images",
  "s3:*": "Upload artifacts",
  "cloudfront:*": "Invalidations"
}
```

### EventBridge Role
```json
{
  "codepipeline:StartPipelineExecution": "Trigger pipeline"
}
```

---

## 📝 Variables Cần Khai Báo

### Trong `variables.tf`

```hcl
variable "github_organization" {
  type        = string
  description = "GitHub organization or username"
}

variable "backend_repo_name" {
  type        = string
  description = "Backend repository name"
  default     = "backend-api"
}

variable "backend_branch" {
  type        = string
  description = "Backend branch to deploy"
  default     = "main"
}

variable "frontend_repo_name" {
  type        = string
  description = "Frontend repository name"
  default     = "frontend-app"
}

variable "frontend_branch" {
  type        = string
  description = "Frontend branch to deploy"
  default     = "main"
}

variable "enable_backend_pipeline" {
  type        = bool
  description = "Enable backend CI/CD pipeline"
  default     = true
}

variable "enable_frontend_pipeline" {
  type        = bool
  description = "Enable frontend CI/CD pipeline"
  default     = true
}
```

### Trong `example.tfvars`

```hcl
# CI/CD Configuration
github_organization      = "sotatek"
backend_repo_name        = "chartx-backend"
backend_branch           = "develop"
frontend_repo_name       = "chartx-frontend"
frontend_branch          = "develop"
enable_backend_pipeline  = true
enable_frontend_pipeline = true
```

---

## ✅ Checklist Deploy CI/CD

### Prerequisites
- [ ] GitHub Personal Access Token đã tạo
- [ ] Token đã lưu vào Secrets Manager
- [ ] Dockerfile có trong backend repo
- [ ] `package.json` và build script có trong frontend repo
- [ ] GitHub provider configured trong Terraform

### Terraform Provider Config

```hcl
# provider.tf
terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 5.0"
    }
  }
}

provider "github" {
  token = data.aws_secretsmanager_secret_version.github_token.secret_string
}

data "aws_secretsmanager_secret" "github_token" {
  name = "github-token"
}

data "aws_secretsmanager_secret_version" "github_token" {
  secret_id = data.aws_secretsmanager_secret.github_token.id
}
```

### Deploy Steps

1. **Uncomment CI/CD modules trong `main.tf`**
   ```bash
   # Uncomment:
   # - module "trigger_pipeline"
   # - module "pipeline_backend"
   # - module "pipeline_frontend" (optional)
   ```

2. **Terraform Init**
   ```bash
   terraform init
   ```

3. **Terraform Plan**
   ```bash
   terraform plan -var-file="example.tfvars"
   ```

4. **Terraform Apply**
   ```bash
   terraform apply -var-file="example.tfvars"
   ```

5. **Lấy Lambda URL và Secret**
   ```bash
   terraform output lambda_webhook_url
   terraform output lambda_webhook_secret
   ```

6. **Verify GitHub Webhook đã được tạo**
   - Vào GitHub repo → Settings → Webhooks
   - Kiểm tra webhook URL matching Lambda URL
   - Secret matching Lambda secret

7. **Test Pipeline**
   ```bash
   # Push commit to trigger pipeline
   git add .
   git commit -m "test: trigger pipeline"
   git push origin main
   ```

8. **Monitor Pipeline**
   - AWS Console → CodePipeline
   - Xem pipeline progress
   - Check CloudWatch Logs nếu có lỗi

---

## 🐛 Troubleshooting

### Pipeline không trigger sau khi push

**Nguyên nhân**: EventBridge rule không match S3 key prefix

**Fix**:
```bash
# Check S3 bucket có file không
aws s3 ls s3://{bucket-name}/{org}/{repo}/{branch}/

# Check EventBridge rule
aws events list-rules --name-prefix "S3SourceRule"
```

### CodeBuild failed: ECR login error

**Nguyên nhân**: CodeBuild role thiếu quyền ECR

**Fix**: Đảm bảo `codebuild_role` có policy:
```json
{
  "Effect": "Allow",
  "Action": [
    "ecr:GetAuthorizationToken",
    "ecr:BatchCheckLayerAvailability",
    "ecr:PutImage",
    "ecr:InitiateLayerUpload",
    "ecr:UploadLayerPart",
    "ecr:CompleteLayerUpload"
  ],
  "Resource": "*"
}
```

### ECS Deploy failed: Task definition not found

**Nguyên nhân**: `artifact.json` format sai hoặc container name không match

**Fix**: Kiểm tra buildspec tạo `artifact.json` đúng format:
```json
[
  {
    "name": "container-name-from-task-definition",
    "imageUri": "123456789.dkr.ecr.us-east-1.amazonaws.com/repo:tag"
  }
]
```

### GitHub webhook secret mismatch

**Nguyên nhân**: Lambda secret không match GitHub webhook secret

**Fix**: Update GitHub webhook với secret từ Terraform output:
```bash
terraform output lambda_webhook_secret
```

---

## 💰 Cost Estimation

### Per Pipeline Run

- **Lambda**: $0 (trong Free Tier: 1M requests/month)
- **S3 Storage**: ~$0.001/GB/month
- **CodeBuild**:
  - BUILD_GENERAL1_SMALL: $0.005/minute
  - Avg 5 minutes/build: $0.025/build
- **CodePipeline**: $1/active pipeline/month
- **Data Transfer**: S3 → CodeBuild → ECR: Minimal

**Total**: ~$1-2/month cho 1 pipeline với vài builds/day

---

## 🎯 Next Steps

1. **Setup Notifications**: SNS topic cho pipeline failures
2. **Add Tests Stage**: Unit tests, integration tests trước Build
3. **Multi-Environment**: Separate pipelines cho dev/staging/prod
4. **Blue/Green Deployment**: Zero-downtime với CodeDeploy
5. **Rollback Strategy**: Auto-rollback khi health check fail

---

## 📚 References

- [AWS CodePipeline Documentation](https://docs.aws.amazon.com/codepipeline/)
- [AWS CodeBuild Buildspec Reference](https://docs.aws.amazon.com/codebuild/latest/userguide/build-spec-ref.html)
- [GitHub Webhooks Guide](https://docs.github.com/en/developers/webhooks-and-events/webhooks)
