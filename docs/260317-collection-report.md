# DevOps Library Collection Report

**Date:** 2026-03-17
**Purpose:** Thu thap toan bo code DevOps tu cac du an, to chuc theo cloud provider, sanitize sensitive data

## Tong Quan

Da quet 7 du an, thu thap artifacts tu 5 du an co noi dung DevOps, to chuc vao DevOps-Library.

## Du An Da Quet

| Du An | Cloud | Ket Qua |
|-------|-------|---------|
| D1.2-Onel | AWS EKS | Thu thap: Terraform modules (aurora, rds, kms, sg, frontend-site, storage-bucket, route53-cloudfront), Application Helm chart, ArgoCD manifests, GitHub Actions CI |
| D1.3-Izakaya | AWS ECS | Thu thap: 15 Terraform modules (full ECS stack: ACM, ALB, Bastion, CloudFront, ECR, ECS, IAM, Networking, Notify, Pipeline, Route53, S3, Secrets Manager, SES, Trigger) + env example |
| D2-Vauld | AWS ECS | Thu thap: Jenkins Groovy pipelines (backend + frontend), Jenkinsfile, Dockerfiles |
| SWAT-MedAI | VNG Cloud | Thu thap: Full VKE Helm stack (ArgoCD, Prometheus, Loki, Promtail, OTel, Tempo, Ingress Nginx, Cert-Manager, Redis, RabbitMQ, Keycloak, MinIO, DCM4CHEE, Reloader), GitHub Actions .NET CI/CD, Docker patterns |
| Sotalabs-ChartX | GCP | Thu thap: 17 Terraform modules (GKE, GCE, Cloud SQL, Cloud Run, VPC, Cloud Armor, Bucket, etc.), GKE Helm (KEDA, Redis, RabbitMQ, ChromaDB, Gateway, Reloader, Blackbox Exporter, App charts), CloudBuild templates, Docker patterns |
| Sotalabs/Tranleax | AWS ECS | Khong thu thap rieng - terraform modules giong D1.3-Izakaya (cung pattern) |
| ERISA | - | Khong co DevOps artifacts |

## Chi Tiet Thu Thap

### Terraform (3 cloud providers)

**AWS (`terraform/aws/`):**
- `eks/` - EKS cluster + 18 modules (VPC, EKS, RDS, Aurora, ECR, KMS, ACM, SG, Frontend-site, Route53-CloudFront, Storage-bucket, IAM, Secret Manager)
- `ecs-full/` - Full ECS stack tu D1.3-Izakaya (15 modules + env example)
- `ecs-s3-cicd/` - Da co tu truoc (simple ECS + S3 + CodePipeline)

**GCP (`terraform/gcp/`):**
- `modules/` - 17 modules: artifact-registry, bucket, cloud-armor, cloud-sql, cloudbuild, cloudrun, gce, gke, gke-v2, github-webhook, lb_cloudrun, memorystore, memorystore-v2, secret, secret-manager, static-ip, vpc
- `env-example/` - Production shared env (GKE + Cloud Armor + Redis + Backup)

**VNG Cloud (`terraform/vng-cloud/`):**
- Placeholder - SWAT-MedAI su dung VNG Cloud Portal, khong co Terraform code

### Helm Charts (3 K8s platforms)

**EKS (`helm/eks/`):**
- application/ - Generic app chart (deployment, service, ingress, HPA, hooks)
- gitops/ - ArgoCD, ArgoCD Apps, Image Updater, ArgoCD Manifests (full setup pattern)
- observability/ - kube-prometheus-stack, loki-stack, blackbox-exporter
- loadbalancer/ - ALB Controller, Nginx Ingress, Kong Gateway + Cert-Manager
- scaling/ - Karpenter, NodePool/NodeClass
- security/ - Vault, Vault Secrets Operator, External Secrets Operator
- data/ - Redis, Kafka

**GKE (`helm/gke/`):**
- application/ - BE + FE generic charts
- gitops/ - ArgoCD, ArgoCD Apps
- observability/ - Blackbox Exporter
- networking/ - Gateway Chart, Reloader
- scaling/ - KEDA, KEDA Scale Config
- data/ - Redis, RabbitMQ, ChromaDB

**VKE (`helm/vke/`):**
- application/ - SotaRIS generic chart
- gitops/ - ArgoCD, ArgoCD App (with CRDs, configs, components)
- observability/ - kube-prometheus-stack, Loki, Promtail, OpenTelemetry Collector, OpenTelemetry Operator, Tempo Distributed
- networking/ - Ingress Nginx, Cert-Manager, StorageClass
- data/ - Redis, RabbitMQ Cluster Operator
- tools/ - Keycloak, MinIO, DCM4CHEE, Reloader

### CI/CD

**GitHub Actions (`ci-cd/github-actions/`):**
- `eks-microservice-ci.yml` - NestJS monorepo CI/CD cho EKS
- `vng-cloud-dotnet/` - .NET CI, Deploy, Clean Images workflows

**Jenkins (`ci-cd/jenkins/`):**
- `ecs-backend/` - Groovy pipelines cho ECS backend (build + deploy + task definition update)
- `ecs-frontend/` - Groovy pipelines cho ECS frontend
- `Jenkinsfile` - Dev pipeline

**CloudBuild (`ci-cd/cloudbuild/`):**
- `python-app-cloudbuild.yaml` - Python/Celery app build + deploy
- `frontend-cloudbuild.yaml` - Frontend SPA build + deploy
- `nodejs-api-cloudbuild.yaml` - Node.js API build + deploy

### Docker Patterns (`docker/`)

| Pattern | Ngon Ngu | Tu Du An |
|---------|----------|----------|
| dotnet-microservice/ | .NET | SWAT-MedAI |
| nestjs-microservice/ | NestJS | D1.2-Onel |
| nodejs-frontend/ | Node.js | Sotalabs-ChartX |
| python-celery/ | Python + Celery | Sotalabs-ChartX |
| keycloak-custom/ | Java/Keycloak | SWAT-MedAI |

## Bao Mat

- Da xoa toan bo GitHub PAT tokens (ghp_*) trong Jenkins groovy files
- Da thay the org-specific URLs trong CloudBuild configs bang placeholders
- Khong copy: .tfstate, .tfvars, *.enc.yml (SOPS secrets), CSV files, credential files, SSH keys, kubeconfig, VPN configs
- Khong copy: accessKeys.csv tu D2-Vauld

## Thong Ke

| Loai | So Luong |
|------|----------|
| Terraform modules | 50+ modules across 3 providers |
| Helm Charts | 40+ chart directories |
| CI/CD templates | 10+ pipeline configs |
| Docker patterns | 5 language patterns |
| Cloud providers | 3 (AWS, GCP, VNG Cloud) |
| K8s platforms | 3 (EKS, GKE, VKE) |

## Unresolved Questions

- SWAT-MedAI/Infra/modules/vng-cloud-vdb/main.tf da mo trong IDE nhung khong ton tai tren disk - co the da bi xoa hoac o branch khac?
- Sotalabs/Tranleax terraform modules rat giong D1.3-Izakaya - khong copy rieng de tranh trung lap. Neu can tham khao chi tiet, xem truc tiep tai `/Sotalabs/Tranleax/Terraform/`
