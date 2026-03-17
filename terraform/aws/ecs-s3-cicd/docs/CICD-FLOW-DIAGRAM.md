# CI/CD Flow Diagram

## Overall Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          DEVELOPER WORKFLOW                              │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                    git push origin main/develop
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                            GITHUB REPO                                   │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                 │
│  │   Backend    │  │   Frontend   │  │  Dockerfile  │                 │
│  │   (Node.js)  │  │   (React)    │  │  buildspec   │                 │
│  └──────────────┘  └──────────────┘  └──────────────┘                 │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                         GitHub Webhook (POST)
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      AWS LAMBDA FUNCTION                                 │
│  ┌────────────────────────────────────────────────────────────────┐    │
│  │  1. Verify webhook signature với secret                        │    │
│  │  2. Download source code từ GitHub (using PAT)                 │    │
│  │  3. Zip source code                                             │    │
│  │  4. Upload lên S3: {org}/{repo}/{branch}/metadata.zip         │    │
│  └────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                         S3 Object Created Event
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      AWS S3 ARTIFACT BUCKET                              │
│  {env}-{project}-codepipeline-bucket-{random}                           │
│                                                                          │
│  sotatek/                                                                │
│    └── backend-api/                                                      │
│        └── main/                                                         │
│            └── metadata.zip  ◄── Source code here                       │
│    └── frontend-app/                                                     │
│        └── main/                                                         │
│            └── metadata.zip                                              │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                         EventBridge Rule Match
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                     AWS EVENTBRIDGE RULE                                 │
│  Pattern: S3 Object Created                                              │
│  Bucket: artifact-bucket                                                 │
│  Prefix: {org}/{repo}/{branch}/                                          │
│  Target: CodePipeline                                                    │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                           Trigger Pipeline
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                      AWS CODEPIPELINE                                    │
│                                                                          │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  STAGE 1: SOURCE                                                  │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │  - Download metadata.zip từ S3                              │ │  │
│  │  │  - Extract source code                                       │ │  │
│  │  │  - Output: Source_Artifacts                                  │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                              ▼                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  STAGE 2: BUILD (AWS CodeBuild)                                  │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │  BACKEND PIPELINE:                                           │ │  │
│  │  │  1. Login to ECR                                             │ │  │
│  │  │  2. docker build -t image:commit-hash                        │ │  │
│  │  │  3. docker push to ECR                                       │ │  │
│  │  │  4. Create artifact.json for ECS                             │ │  │
│  │  │                                                               │ │  │
│  │  │  FRONTEND PIPELINE:                                          │ │  │
│  │  │  1. npm ci                                                    │ │  │
│  │  │  2. npm run build                                             │ │  │
│  │  │  3. aws s3 sync dist/ to S3 bucket                          │ │  │
│  │  │  4. CloudFront invalidation                                  │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                              ▼                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  STAGE 3: DEPLOY (Backend Only)                                  │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │  - Read artifact.json                                        │ │  │
│  │  │  - ECS update service with new image                         │ │  │
│  │  │  - Rolling update (zero-downtime)                            │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  └──────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                                   │
                         ┌─────────┴─────────┐
                         │                   │
                    (Backend)           (Frontend)
                         │                   │
                         ▼                   ▼
        ┌────────────────────────┐  ┌─────────────────────┐
        │     AWS ECR            │  │   AWS S3 + CF       │
        │  (Docker Images)       │  │  (Static Files)     │
        └────────────────────────┘  └─────────────────────┘
                         │                   │
                         ▼                   │
        ┌────────────────────────┐           │
        │     AWS ECS            │           │
        │   (Fargate Tasks)      │           │
        └────────────────────────┘           │
                         │                   │
                         ▼                   ▼
        ┌────────────────────────┐  ┌─────────────────────┐
        │     ALB                │  │   CloudFront        │
        │  api.datnx.devops...   │  │  ui.datnx.devops... │
        └────────────────────────┘  └─────────────────────┘
                         │                   │
                         └─────────┬─────────┘
                                   ▼
                         ┌─────────────────────┐
                         │    END USERS        │
                         └─────────────────────┘
```

## Detailed Component Interaction

### 1. GitHub → Lambda Flow

```
┌──────────────┐
│   GitHub     │
│   Webhook    │
└──────┬───────┘
       │ POST Request
       │ Headers:
       │   X-Hub-Signature-256: sha256=...
       │   X-GitHub-Event: push
       │ Body:
       │   {
       │     repository: { name, url },
       │     ref: "refs/heads/main",
       │     head_commit: { id, message }
       │   }
       ▼
┌──────────────────┐
│  Lambda Handler  │
│                  │
│  1. Verify sig   │
│  2. Download     │────► GitHub API (với PAT)
│  3. Zip          │
│  4. S3 Upload    │────► S3 Bucket
└──────────────────┘
```

### 2. S3 → EventBridge → CodePipeline

```
┌──────────────┐
│  S3 Bucket   │
│              │
│  New object: │
│  sotatek/    │
│  backend/    │
│  main/       │
│  metadata.zip│
└──────┬───────┘
       │ S3 Event
       │ (via EventBridge)
       ▼
┌──────────────────┐
│  EventBridge     │
│  Rule Pattern:   │
│  {               │
│    source: s3,   │
│    detail-type:  │
│      "Object     │
│       Created"   │
│    detail: {     │
│      bucket,     │
│      key prefix  │
│    }             │
│  }               │
└──────┬───────────┘
       │ Match → Trigger
       ▼
┌──────────────────┐
│  CodePipeline    │
│  Execution ID:   │
│  abc-123-xyz     │
└──────────────────┘
```

### 3. CodeBuild Build Process (Backend)

```
┌─────────────────────────────────────────────────┐
│          CodeBuild Container                     │
│                                                  │
│  Environment Variables:                          │
│  - AWS_ACCOUNT_ID                                │
│  - ECR_REPO_URL                                  │
│  - IMAGE_TAG=latest                              │
│  - CONTAINER_NAME=datnx-lab-api                  │
│                                                  │
│  ┌────────────────────────────────────────────┐ │
│  │  pre_build:                                 │ │
│  │  $ aws ecr get-login-password | docker login│ │
│  │  $ COMMIT_HASH=$(git rev-parse --short HEAD)│ │
│  └────────────────────────────────────────────┘ │
│              ▼                                   │
│  ┌────────────────────────────────────────────┐ │
│  │  build:                                     │ │
│  │  $ docker build -t $ECR_REPO:$COMMIT_HASH . │ │
│  │  $ docker tag ... :latest                   │ │
│  └────────────────────────────────────────────┘ │
│              ▼                                   │
│  ┌────────────────────────────────────────────┐ │
│  │  post_build:                                │ │
│  │  $ docker push $ECR_REPO:$COMMIT_HASH       │ │
│  │  $ docker push $ECR_REPO:latest             │ │
│  │  $ echo '[{"name":"api","imageUri":"..."}]'│ │
│  │    > working_dir/artifact.json              │ │
│  └────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────┘
                    ▼
        ┌───────────────────────┐
        │  Build Artifacts      │
        │  working_dir/         │
        │    artifact.json      │
        └───────────────────────┘
```

### 4. ECS Deployment Process

```
┌─────────────────────────────────────────────────┐
│         CodePipeline Deploy Stage                │
│                                                  │
│  1. Read artifact.json                           │
│     {                                            │
│       "name": "datnx-lab-api",                   │
│       "imageUri": "123.ecr...com/api:abc123"     │
│     }                                            │
│                                                  │
│  2. ECS UpdateService API Call                   │
│     - ClusterName: datnx-lab-cluster             │
│     - ServiceName: datnx-lab-api-service         │
│     - forceNewDeployment: true                   │
└─────────────────────────────────────────────────┘
                    ▼
┌─────────────────────────────────────────────────┐
│         ECS Service Update Process               │
│                                                  │
│  Current State:                                  │
│  ┌──────────┐ ┌──────────┐                      │
│  │ Task 1   │ │ Task 2   │                      │
│  │ (old)    │ │ (old)    │                      │
│  └──────────┘ └──────────┘                      │
│                                                  │
│  Rolling Update:                                 │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐        │
│  │ Task 1   │ │ Task 2   │ │ Task 3   │        │
│  │ (old)    │ │ (old)    │ │ (new)    │◄── Start│
│  └──────────┘ └──────────┘ └──────────┘        │
│                                 ▼ Health check OK│
│  ┌──────────┐ ┌──────────┐ ┌──────────┐        │
│  │ Task 1   │ │ Task 3   │ │ Task 4   │        │
│  │ (old)    │ │ (new)    │ │ (new)    │◄── Start│
│  └──────────┘ └──────────┘ └──────────┘        │
│      ▼ Stop      ▼ Healthy     ▼ Health check OK│
│  New State:                                      │
│  ┌──────────┐ ┌──────────┐                      │
│  │ Task 3   │ │ Task 4   │                      │
│  │ (new)    │ │ (new)    │                      │
│  └──────────┘ └──────────┘                      │
└─────────────────────────────────────────────────┘
```

## IAM Role Flow

```
┌──────────────────┐
│  Lambda Role     │
│                  │
│  Permissions:    │
│  - s3:PutObject  │─────► Upload metadata.zip
│  - logs:*        │─────► CloudWatch Logs
└──────────────────┘

┌──────────────────┐
│  Pipeline Role   │
│                  │
│  Permissions:    │
│  - s3:GetObject  │─────► Download artifacts
│  - codebuild:*   │─────► Start CodeBuild
│  - codedeploy:*  │─────► Trigger deploy
└──────────────────┘

┌──────────────────┐
│  CodeBuild Role  │
│                  │
│  Permissions:    │
│  - ecr:*         │─────► Push Docker images
│  - s3:*          │─────► Upload/download artifacts
│  - secretsmgr:*  │─────► Read secrets
│  - cloudfront:*  │─────► Invalidate cache
└──────────────────┘

┌──────────────────┐
│  EventBridge Role│
│                  │
│  Permissions:    │
│  - codepipeline: │
│    StartPipeline │─────► Trigger CodePipeline
│    Execution     │
└──────────────────┘
```

## Time Sequence

```
Time    Event
────────────────────────────────────────────────────
T+0s    Developer: git push origin main
T+1s    GitHub: Webhook POST to Lambda
T+2s    Lambda: Download source from GitHub
T+5s    Lambda: Upload to S3
T+6s    EventBridge: Detect S3 event
T+7s    CodePipeline: Start execution
T+10s   CodePipeline: Source stage (download from S3)
T+15s   CodeBuild: Start container
T+20s   CodeBuild: pre_build (ECR login)
T+120s  CodeBuild: build (Docker build)
T+180s  CodeBuild: post_build (push to ECR)
T+185s  CodePipeline: Deploy stage start
T+190s  ECS: Start new task (Task 3)
T+200s  ECS: Health check OK for Task 3
T+210s  ECS: Start new task (Task 4)
T+220s  ECS: Health check OK for Task 4
T+225s  ECS: Stop old tasks (Task 1, Task 2)
T+230s  ✅ Deployment Complete
```

## Error Handling Flow

```
┌─────────────────────────────────────────────────┐
│  Pipeline Execution                              │
│                                                  │
│  Stage: Source  ─────► ✅ Success                │
│                                                  │
│  Stage: Build   ─────► ❌ Failed                 │
│                         │                        │
│                         ├─► CodeBuild Logs       │
│                         ├─► SNS Notification     │
│                         └─► Pipeline STOP        │
│                                                  │
│  Stage: Deploy  ─────► 🚫 Not executed           │
│                                                  │
└─────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────┐
│  ECS Deployment Error                            │
│                                                  │
│  New Task Start ─────► ❌ Health check failed    │
│                         │                        │
│                         ├─► Circuit Breaker      │
│                         │   triggers             │
│                         │                        │
│                         ├─► Auto Rollback        │
│                         │   to previous version  │
│                         │                        │
│                         └─► Keep old tasks       │
│                             running              │
└─────────────────────────────────────────────────┘
```
