# Buildspec Migration Guide

## Overview
Buildspec đã được chuyển từ Terraform template sang code repository để Dev team có thể tự quản lý CI/CD process.

## Backend Repository Setup (`Monolithic-Express`)

### 1. Tạo cấu trúc folder

```bash
cd Monolithic-Express
mkdir -p ci
```

### 2. Tạo file `ci/buildspec.yml`

```yaml
version: 0.2

env:
  shell: bash
  # Secrets Manager - AWS CodeBuild sẽ tự động inject
  secrets-manager:
    GITHUB_TOKEN: $GITHUB_TOKEN_SECRET_NAME

phases:
  pre_build:
    on-failure: ABORT
    commands:
      - echo "Start pre build phase"
      - export REPO_NAME=$(jq -r '.repo_name' metadata.json)
      - export BRANCH_NAME=$(jq -r '.branch_name' metadata.json)
      - export COMMIT_HASH=$(jq -r '.commit_id' metadata.json)
      - echo "GITHUB_TOKEN is set"
      - mkdir working_dir && cd working_dir
      - git clone https://oauth2:$GITHUB_TOKEN@github.com/$REPO_NAME .
      - git checkout $BRANCH_NAME
      - echo "Logging in to Amazon ECR..."
      - aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ACCOUNTID.dkr.ecr.$AWS_REGION.amazonaws.com
      - export IMAGE_TAG=$COMMIT_HASH
      - export REPOSITORY_URI=$ACCOUNTID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO_NAME
      - echo "REPOSITORY_URI:" $REPOSITORY_URI

  build:
    commands:
      - ls -la
      - docker build -f Dockerfile . -t $REPOSITORY_URI:$IMAGE_TAG
      - echo "Build started on" $(date) "at commitID:" $COMMIT_HASH
      - echo "Adding ENV, config... IMAGE_TAG:" $IMAGE_TAG
      - echo "Building the Docker image..." $REPOSITORY_URI:$IMAGE_TAG

  post_build:
    commands:
      - echo "Build completed on" $(date)
      - echo "Pushing to repo"
      - docker push $REPOSITORY_URI:$IMAGE_TAG
      - echo "Promote image tag to latest"
      - docker tag $REPOSITORY_URI:$IMAGE_TAG $REPOSITORY_URI:latest
      - docker push $REPOSITORY_URI:latest
      - echo "Writing image definitions file with IMAGE_TAG:" $IMAGE_TAG
      - printf '[{"name":"%s","imageUri":"%s"}]' $CONTAINER $REPOSITORY_URI:$IMAGE_TAG > artifact.json
      - ls -la
      - cat artifact.json

artifacts:
  name: artifacts
  files:
    - 'artifact.json'
```

### 3. Commit và push

```bash
git add ci/buildspec.yml
git commit -m "ci: add CodeBuild buildspec for AWS pipeline"
git push origin staging
```

## Environment Variables Explained

### Tự động inject bởi AWS CodeBuild (từ Terraform):

| Variable | Source | Description |
|----------|--------|-------------|
| `$ACCOUNTID` | Terraform | AWS Account ID |
| `$AWS_REGION` | Terraform | AWS Region (e.g., us-east-1) |
| `$ECR_REPO_NAME` | Terraform | ECR repository name |
| `$CONTAINER` | Terraform | ECS container name |
| `$GITHUB_TOKEN_SECRET_NAME` | Terraform | Secret name in AWS Secrets Manager |

### Tự động inject bởi Lambda trigger:

| Variable | Source | Description |
|----------|--------|-------------|
| `metadata.json` | Lambda | Contains repo_name, branch_name, commit_id |
| `$REPO_NAME` | metadata.json | Full repo path (e.g., Rayloveyou/Monolithic-Express) |
| `$BRANCH_NAME` | metadata.json | Branch name (e.g., staging) |
| `$COMMIT_HASH` | metadata.json | Git commit SHA |

### Secrets Manager (type: SECRETS_MANAGER):

| Variable | Type | Description |
|----------|------|-------------|
| `$GITHUB_TOKEN` | Secret | GitHub Personal Access Token from AWS Secrets Manager |

## How It Works

### 1. Terraform Configuration (đã update)

```hcl
# main.tf
module "pipeline_backend" {
  buildspec_file = "ci/buildspec.yml"  # Path trong code repo

  buildspec_variables = [
    {
      key   = "ACCOUNTID"
      value = data.aws_caller_identity.current.account_id
    },
    {
      key   = "GITHUB_TOKEN_SECRET_NAME"
      value = module.secrets_manager_github.secret_name
      type  = "SECRETS_MANAGER"  # Đặc biệt: fetch từ Secrets Manager
    }
  ]
}
```

### 2. CodeBuild Execution

Khi CodePipeline trigger CodeBuild:

1. **Load buildspec**: CodeBuild fetch `ci/buildspec.yml` từ source code
2. **Inject variables**:
   - `PLAINTEXT` variables → inject trực tiếp as environment variables
   - `SECRETS_MANAGER` variables → fetch từ AWS Secrets Manager trước, sau đó inject
3. **Run phases**: Execute pre_build → build → post_build

### 3. Variable Access in buildspec.yml

```yaml
# PLAINTEXT variables - dùng trực tiếp
- echo $ACCOUNTID
- echo $AWS_REGION

# SECRETS_MANAGER variables - dùng trong secrets-manager block
secrets-manager:
  GITHUB_TOKEN: $GITHUB_TOKEN_SECRET_NAME  # CodeBuild tự động resolve

# Sau đó dùng trong commands
- git clone https://oauth2:$GITHUB_TOKEN@github.com/$REPO_NAME .
```

## Terraform Changes Summary

### modules/pipeline_ecs_be/pipeline-ecs.tf
```hcl
# BEFORE
source {
  type      = "CODEPIPELINE"
  buildspec = templatefile("${var.buildspec_file}", {})
}

# AFTER
source {
  type      = "CODEPIPELINE"
  buildspec = var.buildspec_file  # Path to buildspec in code repo
}
```

### main.tf
```hcl
# BEFORE
buildspec_file = "./build_spec/be-api.tftpl"

# AFTER
buildspec_file = "ci/buildspec.yml"  # Path relative to repo root
```

## Benefits

✅ **Dev Team Ownership**: Dev có thể tự modify build process
✅ **Version Control**: Buildspec được versioning cùng code
✅ **GitOps Workflow**: Giống GitHub Actions/GitLab CI
✅ **Separation of Concerns**: Infrastructure (Terraform) vs Build Logic (buildspec)
✅ **No Template Complexity**: Không cần templatefile, truyền variables qua CodeBuild project

## Next Steps

1. ✅ Apply Terraform changes
2. ⏳ Commit `ci/buildspec.yml` to Backend repo
3. ⏳ Test pipeline trigger via GitHub webhook
4. ⏳ Verify build logs in AWS CodeBuild console
