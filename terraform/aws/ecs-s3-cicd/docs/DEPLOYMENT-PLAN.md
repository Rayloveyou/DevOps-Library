# CI/CD Deployment Plan

## Prerequisites Checklist

- [ ] Core infrastructure deployed (VPC, ECS, ALB, etc.)
- [ ] GitHub Personal Access Token created
- [ ] Token stored in AWS Secrets Manager
- [ ] GitHub provider configured in Terraform
- [ ] Buildspec files created

## Phase 1: Deploy Trigger Pipeline Module

### 1.1 Uncomment Module

Edit `main.tf`:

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

### 1.2 Deploy

```bash
cd /path/to/terraform/aws/ecs-s3-cicd

# Initialize (if needed)
terraform init

# Plan to review
terraform plan -target=module.trigger_pipeline

# Apply
terraform apply -target=module.trigger_pipeline
```

### 1.3 Verify Outputs

```bash
# Check all trigger_pipeline outputs
terraform output | grep trigger

# Important outputs:
terraform output lambda_webhook_url
terraform output lambda_webhook_secret
terraform output artifact_bucket_name
terraform output codepipeline_role_arn
terraform output codebuild_role_arn
```

**Expected outputs:**
```
lambda_webhook_url = "https://abc123xyz.lambda-url.us-east-1.on.aws"
lambda_webhook_secret = "random16chars"
artifact_bucket_name = "dev-datnx-codepipeline-bucket-xyz12345"
codepipeline_role_arn = "arn:aws:iam::123456789:role/dev-datnx-codepipeline-role"
codebuild_role_arn = "arn:aws:iam::123456789:role/dev-datnx-codebuild-role"
```

### 1.4 Verify AWS Resources Created

```bash
# Check Lambda function
aws lambda list-functions | grep webhook-endpoint

# Check S3 bucket
aws s3 ls | grep codepipeline-bucket

# Check IAM roles
aws iam list-roles | grep -E "(codepipeline|codebuild|event_role)"
```

### 1.5 Test Lambda Function

**Manual test with curl:**

```bash
LAMBDA_URL=$(terraform output -raw lambda_webhook_url)

curl -X POST $LAMBDA_URL \
  -H "Content-Type: application/json" \
  -d '{
    "repository": {"name": "test"},
    "ref": "refs/heads/main",
    "head_commit": {"id": "test123"}
  }'
```

**Check CloudWatch Logs:**

```bash
aws logs tail /aws/lambda/dev-datnx-webhook-endpoint --follow
```

**Expected log output:**
```
START RequestId: xxx Version: $LATEST
Received webhook for repository: test
Branch: main
Commit: test123
END RequestId: xxx
```

---

## Phase 2: Deploy Backend Pipeline

### 2.1 Create Buildspec File

Create `buildspecs/buildspec-backend.yml`:

```yaml
version: 0.2

phases:
  pre_build:
    commands:
      - echo Logging in to Amazon ECR...
      - aws ecr get-login-password --region $AWS_DEFAULT_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com
      - COMMIT_HASH=$(echo $CODEBUILD_RESOLVED_SOURCE_VERSION | cut -c 1-7)
      - IMAGE_TAG=${IMAGE_TAG:-latest}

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
      - echo Creating artifact.json for ECS deployment...
      - mkdir -p working_dir
      - printf '[{"name":"%s","imageUri":"%s"}]' $CONTAINER_NAME $ECR_REPO_URL:$IMAGE_TAG > working_dir/artifact.json
      - cat working_dir/artifact.json

artifacts:
  files:
    - working_dir/artifact.json
```

### 2.2 Update Variables

Add to `terraform.tfvars`:

```hcl
# GitHub Config
github_organization = "sotatek"
backend_repo_name   = "chartx-backend"
backend_branch      = "develop"

# Enable backend pipeline
enable_backend_pipeline = true
```

Add to `variables.tf`:

```hcl
variable "github_organization" {
  type        = string
  description = "GitHub organization or username"
}

variable "backend_repo_name" {
  type        = string
  description = "Backend repository name"
}

variable "backend_branch" {
  type        = string
  description = "Backend branch to deploy"
  default     = "main"
}

variable "enable_backend_pipeline" {
  type        = bool
  description = "Enable backend CI/CD pipeline"
  default     = false
}
```

### 2.3 Uncomment Module

Edit `main.tf`:

```hcl
module "pipeline_backend" {
  count  = var.enable_backend_pipeline ? 1 : 0
  source = "./modules/pipeline_ecs_be"

  # Git config
  organization = var.github_organization
  gitRepo      = var.backend_repo_name
  gitBranch    = var.backend_branch

  # Project info
  project = var.name_prefix
  env     = var.environment

  # IAM roles from trigger_pipeline
  codepipelineRoleArn         = module.trigger_pipeline.codepipeline_role_arn
  codebuildRoleArn            = module.trigger_pipeline.codebuild_role_arn
  event_role_codepipeline_arn = module.trigger_pipeline.event_role_arn

  # S3 artifact bucket
  bucketName = module.trigger_pipeline.artifact_bucket_name

  # ECS config
  ClusterName = module.ecs.cluster_name
  serviceName = module.ecs.service_name
  ecs_services = {
    "${var.backend_repo_name}" = {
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

  # VPC config (if CodeBuild needs private resources access)
  enable_vpc_config_codebuild = false
  vpc_id                      = ""
  codebuild_subnets           = []

  # GitHub webhook
  github_webhook  = true
  lambda_endpoint = module.trigger_pipeline.lambda_url
  lambda_secret   = module.trigger_pipeline.lambda_secret
}
```

### 2.4 Deploy

```bash
terraform apply -target=module.pipeline_backend
```

### 2.5 Verify Pipeline Created

```bash
# List CodePipelines
aws codepipeline list-pipelines

# Get pipeline details
aws codepipeline get-pipeline --name dev-backend-api

# Check CodeBuild project
aws codebuild list-projects
```

### 2.6 Verify GitHub Webhook

```bash
# Using GitHub CLI
gh api repos/sotatek/chartx-backend/hooks

# Or check via browser
# https://github.com/sotatek/chartx-backend/settings/hooks
```

**Expected webhook config:**
- URL: `https://xxx.lambda-url.us-east-1.on.aws`
- Content type: `application/json`
- Secret: `<lambda_secret>`
- Events: `push`

---

## Phase 3: Test End-to-End Pipeline

### 3.1 Manual Pipeline Trigger

```bash
# Trigger pipeline manually
aws codepipeline start-pipeline-execution \
  --name dev-backend-api
```

### 3.2 Monitor Pipeline Execution

```bash
# Get latest execution
aws codepipeline list-pipeline-executions \
  --pipeline-name dev-backend-api

# Watch pipeline in real-time
watch -n 5 'aws codepipeline get-pipeline-state --name dev-backend-api'
```

**Or use AWS Console:**
- Navigate to: CodePipeline → Pipelines → dev-backend-api
- Watch stages: Source → Build → Deploy

### 3.3 Monitor CodeBuild Logs

```bash
# Get build ID
BUILD_ID=$(aws codebuild list-builds-for-project \
  --project-name dev-datnx-backend-api \
  --max-items 1 \
  --query 'ids[0]' --output text)

# Tail logs
aws logs tail /aws/codebuild/dev-datnx-backend-api --follow
```

### 3.4 Test with Real GitHub Push

```bash
cd /path/to/backend-repo

# Make a change
echo "# Test CI/CD" >> README.md

git add .
git commit -m "test: trigger CI/CD pipeline"
git push origin develop
```

**Expected flow:**
1. GitHub webhook triggers Lambda
2. Lambda downloads source, uploads to S3
3. EventBridge detects S3 event
4. CodePipeline starts execution
5. CodeBuild builds Docker image, pushes to ECR
6. ECS deploys new image with rolling update

### 3.5 Verify Deployment Success

```bash
# Check ECS service events
aws ecs describe-services \
  --cluster datnx-lab-cluster \
  --services datnx-lab-api-service \
  --query 'services[0].events[0:5]'

# Check running tasks
aws ecs list-tasks \
  --cluster datnx-lab-cluster \
  --service-name datnx-lab-api-service

# Check task definition
aws ecs describe-task-definition \
  --task-definition <task-definition-arn> \
  --query 'taskDefinition.containerDefinitions[0].image'
```

**Expected:** Image tag should be updated to new commit hash or `latest`

---

## Phase 4: Deploy Frontend Pipeline (Optional)

### 4.1 Create Buildspec File

Create `buildspecs/buildspec-frontend.yml`:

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

### 4.2 Update Variables

```hcl
# terraform.tfvars
frontend_repo_name       = "chartx-frontend"
frontend_branch          = "develop"
enable_frontend_pipeline = true
```

### 4.3 Deploy

```bash
terraform apply -target=module.pipeline_frontend
```

### 4.4 Test

```bash
cd /path/to/frontend-repo

echo "/* Test */" >> src/App.tsx
git add .
git commit -m "test: trigger frontend CI/CD"
git push origin develop
```

---

## Phase 5: Monitoring & Alerting

### 5.1 Setup SNS Topic for Alerts

```hcl
# Add to main.tf
resource "aws_sns_topic" "pipeline_alerts" {
  name = "${var.name_prefix}-pipeline-alerts"
}

resource "aws_sns_topic_subscription" "pipeline_email" {
  topic_arn = aws_sns_topic.pipeline_alerts.arn
  protocol  = "email"
  endpoint  = "your-email@example.com"
}
```

### 5.2 Add CloudWatch Event Rule for Pipeline Failures

```hcl
resource "aws_cloudwatch_event_rule" "pipeline_failed" {
  name        = "${var.name_prefix}-pipeline-failed"
  description = "Trigger on CodePipeline failures"

  event_pattern = jsonencode({
    source      = ["aws.codepipeline"]
    detail-type = ["CodePipeline Pipeline Execution State Change"]
    detail = {
      state = ["FAILED"]
    }
  })
}

resource "aws_cloudwatch_event_target" "sns" {
  rule      = aws_cloudwatch_event_rule.pipeline_failed.name
  target_id = "SendToSNS"
  arn       = aws_sns_topic.pipeline_alerts.arn
}
```

---

## Rollback Plan

### If Pipeline Fails

**Rollback CodePipeline:**
```bash
# Stop current execution
aws codepipeline stop-pipeline-execution \
  --pipeline-name dev-backend-api \
  --pipeline-execution-id <execution-id> \
  --abandon
```

**Rollback ECS to Previous Version:**
```bash
# Get previous task definition
PREV_TASK_DEF=$(aws ecs describe-services \
  --cluster datnx-lab-cluster \
  --services datnx-lab-api-service \
  --query 'services[0].deployments[1].taskDefinition' \
  --output text)

# Update service to use previous task definition
aws ecs update-service \
  --cluster datnx-lab-cluster \
  --service datnx-lab-api-service \
  --task-definition $PREV_TASK_DEF \
  --force-new-deployment
```

### If Complete Rollback Needed

```bash
# Destroy CI/CD modules only
terraform destroy \
  -target=module.pipeline_frontend \
  -target=module.pipeline_backend \
  -target=module.trigger_pipeline
```

---

## Success Criteria

- [ ] Trigger pipeline module deployed successfully
- [ ] Lambda webhook responding to requests
- [ ] S3 artifact bucket created
- [ ] IAM roles created with correct permissions
- [ ] Backend pipeline created
- [ ] GitHub webhook configured automatically
- [ ] Manual pipeline execution successful
- [ ] Git push triggers pipeline automatically
- [ ] CodeBuild builds and pushes image to ECR
- [ ] ECS deploys new image successfully
- [ ] Application accessible via ALB
- [ ] Frontend pipeline deployed (if applicable)
- [ ] CloudFront cache invalidation working

---

## Troubleshooting

See [CICD-ARCHITECTURE-GUIDE.md](./CICD-ARCHITECTURE-GUIDE.md#-troubleshooting) for detailed troubleshooting steps.

## Next Steps

1. Setup multi-environment pipelines (dev/staging/prod)
2. Add approval stage for production deployments
3. Implement blue/green deployment strategy
4. Add automated tests stage before build
5. Setup cost monitoring and alerts
