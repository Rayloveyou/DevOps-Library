# DevOps Library

Personal DevOps knowledge base - collected and sanitized from real-world projects across multiple cloud providers.

## Structure

```
DevOps-Library/
├── terraform/
│   ├── aws/
│   │   ├── eks/                         # EKS cluster + modules
│   │   │   └── modules/                 # vpc, eks, rds, aurora, ecr, kms, acm, sg,
│   │   │                                # frontend-site, route53-cloudfront, storage-bucket
│   │   ├── ecs-full/                    # Full ECS (15 modules)
│   │   │   └── modules/                 # alb, bastion, cloudfront, ecr, ecs, iam-ecs,
│   │   │                                # networking, notify, pipeline_ecs_be,
│   │   │                                # pipeline_s3&cf_fe, route53, s3, secrets-manager,
│   │   │                                # ses, trigger_pipeline
│   │   └── ecs-s3-cicd/                 # Simple ECS + S3 + CodePipeline
│   ├── gcp/
│   │   ├── modules/                     # 17 modules: artifact-registry, bucket,
│   │   │                                # cloud-armor, cloud-sql, cloudbuild, cloudrun,
│   │   │                                # gce, gke, gke-v2, github-webhook, lb_cloudrun,
│   │   │                                # memorystore, memorystore-v2, secret,
│   │   │                                # secret-manager, static-ip, vpc
│   │   └── env-example/                 # GKE + Cloud Armor + Redis + Backup production ref
│   └── vng-cloud/                       # Placeholder (VNG Cloud uses portal, no Terraform)
│
├── helm/
│   ├── eks/                             # AWS EKS
│   │   ├── application/                 # Generic app chart (deploy, svc, ingress, hpa, hooks)
│   │   ├── gitops/
│   │   │   ├── argocd/                  # ArgoCD server
│   │   │   ├── argocd-apps/             # App-of-apps
│   │   │   ├── argocd-image-updater/    # Automatic image tag updates
│   │   │   ├── argocd-manifests/        # Raw ArgoCD k8s manifests pattern
│   │   │   ├── gha-runner-scale-set/    # GitHub Actions self-hosted runner
│   │   │   └── gha-runner-scale-set-controller/
│   │   ├── observability/
│   │   │   ├── kube-prometheus-stack/   # Prometheus + Grafana + Alertmanager
│   │   │   ├── prometheus/              # Standalone Prometheus
│   │   │   ├── grafana/                 # Standalone Grafana
│   │   │   ├── loki/                    # Loki standalone
│   │   │   ├── loki-stack/              # Loki + Promtail + Grafana bundle
│   │   │   ├── promtail/                # Log shipper
│   │   │   └── prometheus-blackbox-exporter/
│   │   ├── loadbalancer/
│   │   │   ├── alb/                     # AWS Load Balancer Controller + CRDs
│   │   │   ├── nginx/                   # Nginx Ingress + Cert-Manager
│   │   │   └── kong-gateway/            # Kong API Gateway + Cert-Manager
│   │   ├── scaling/
│   │   │   ├── karpenter/               # Node autoscaler
│   │   │   ├── karpenter-nodepool-nodeclass/
│   │   │   └── cluster-autoscaler/      # Classic node autoscaler
│   │   ├── security/
│   │   │   ├── vault/                   # HashiCorp Vault
│   │   │   ├── vault-secrets-operator/  # VSO
│   │   │   ├── external-secrets-operator/ # ESO
│   │   │   └── cert-manager/            # Certificate management
│   │   ├── data/
│   │   │   ├── redis/                   # Redis cluster
│   │   │   └── kafka/                   # Kafka cluster
│   │   └── tools/
│   │       └── pgadmin4/                # PostgreSQL admin UI
│   │
│   ├── gke/                             # GCP GKE
│   │   ├── application/                 # Generic BE + FE app charts
│   │   ├── gitops/
│   │   │   ├── argocd/                  # ArgoCD server
│   │   │   ├── argocd-apps/             # App-of-apps
│   │   │   └── argocd-secrets/          # ArgoCD secret management
│   │   ├── observability/
│   │   │   ├── kube-prometheus-stack/   # Prometheus + Grafana
│   │   │   ├── prometheus-blackbox-exporter/
│   │   │   ├── loki/                    # Loki
│   │   │   ├── tempo/                   # Distributed tracing
│   │   │   └── beyla/                   # eBPF auto-instrumentation
│   │   ├── networking/
│   │   │   ├── gateway-chart/           # Gateway API
│   │   │   ├── kong-gateway/            # Kong API Gateway
│   │   │   ├── external-dns/            # External DNS
│   │   │   └── reloader/                # Config reload trigger
│   │   ├── scaling/
│   │   │   ├── keda/                    # Event-driven autoscaler
│   │   │   └── keda-scale-config/       # KEDA ScaledObject configs
│   │   ├── security/
│   │   │   └── eso/                     # External Secrets Operator
│   │   ├── messaging/
│   │   │   └── strimzi-operator/        # Kafka operator (K8s-native)
│   │   ├── data/
│   │   │   ├── redis/                   # Redis
│   │   │   ├── rabbitmq/                # RabbitMQ Cluster Operator
│   │   │   ├── chromadb/                # ChromaDB (vector DB)
│   │   │   ├── neo4j/                   # Neo4j graph DB
│   │   │   ├── kafka-ui/                # Kafka UI
│   │   │   └── qdrant/                  # Qdrant vector DB
│   │   └── tools/
│   │       └── k8s-dashboard/           # Kubernetes Dashboard
│   │
│   └── vke/                             # VNG Cloud VKE
│       ├── application/
│       │   └── sotaris/                 # Generic app chart (deploy, svc, ingress, hpa)
│       ├── gitops/
│       │   ├── argocd/                  # ArgoCD server (VKE-specific overrides)
│       │   └── argocd-app/              # App-of-apps pattern
│       ├── observability/
│       │   ├── kube-prometheus-stack/   # Prometheus overrides
│       │   ├── loki/                    # Loki overrides
│       │   ├── promtail/                # Log shipper
│       │   ├── opentelemetry-collector/ # OTel Collector
│       │   ├── opentelemetry-operator/  # OTel Operator
│       │   └── tempo-distributed/       # Distributed tracing
│       ├── networking/
│       │   ├── ingress-nginx/           # Nginx Ingress (VNG Cloud VLB annotations)
│       │   ├── cert-manager/            # Certificate management
│       │   └── storageclass/            # Storage class definitions
│       ├── data/
│       │   ├── redis/                   # Redis overrides
│       │   └── rabbitmq-cluster-operator/ # RabbitMQ Cluster Operator
│       └── tools/
│           ├── keycloak/                # IAM / SSO
│           ├── minio/                   # Object storage
│           └── reloader/                # Config reload trigger
│
├── ci-cd/
│   ├── github-actions/
│   │   ├── eks-microservice-ci.yml      # NestJS monorepo CI for EKS
│   │   └── vng-cloud-dotnet/            # .NET CI/CD (build, deploy, clean images)
│   ├── jenkins/
│   │   ├── ecs-backend/                 # Groovy pipelines for ECS backend
│   │   ├── ecs-frontend/                # Groovy pipelines for ECS frontend
│   │   └── Jenkinsfile                  # Dev Jenkinsfile
│   └── cloudbuild/
│       ├── python-app-cloudbuild.yaml   # Python/Celery on GCP
│       ├── frontend-cloudbuild.yaml     # Frontend SPA on GCP
│       └── nodejs-api-cloudbuild.yaml   # Node.js API on GCP
│
├── docker/
│   ├── dotnet-microservice/             # .NET 9 multi-stage build
│   ├── nestjs-microservice/             # NestJS monorepo multi-stage
│   ├── nodejs-frontend/                 # Node.js SPA build
│   ├── python-celery/                   # Python + Celery (base, app, celery variants)
│   └── keycloak-custom/                 # Custom Keycloak image
│
├── monolithic-SPA-Express/              # Monolithic Express + SPA K8s deployment pattern
├── docs/                                # Learning notes, reports
└── plans/                               # Implementation plans
```

## Source Projects

| Project | Cloud | Architecture | Key Contribution |
|---------|-------|-------------|-----------------|
| D1.2-Onel | AWS | EKS + Microservices | Terraform EKS modules, Helm (ArgoCD, Vault, Kafka, Karpenter, GHA Runner), GitHub Actions |
| D1.3-Izakaya | AWS | ECS + Serverless FE | Terraform ECS (15 modules), CodePipeline |
| D2-Vauld | AWS | ECS + Jenkins | Jenkins Groovy pipelines |
| Sotalabs-ChartX | GCP | GKE + Multi-tenant | Terraform GCP (17 modules), CloudBuild, KEDA, Neo4j, Qdrant, Strimzi |
| SWAT-MedAI | VNG Cloud | VKE + ArgoCD | Helm VKE (full observability OTel+Tempo), Keycloak, MinIO |

## Tools Coverage

| Category | AWS EKS | GCP GKE | VNG Cloud VKE |
|----------|---------|---------|----------------|
| **IaC** | Terraform (eks, ecs-full, ecs-s3-cicd) | Terraform (17 modules) | - |
| **GitOps** | ArgoCD + Image Updater + GHA Runner | ArgoCD | ArgoCD |
| **Monitoring** | Prometheus Stack / Standalone | Prometheus Stack | Prometheus |
| **Logging** | Loki / Loki-Stack / Promtail | Loki | Loki + Promtail |
| **Tracing** | - | Tempo + Beyla | OTel + Tempo |
| **Ingress** | ALB / Nginx / Kong | Gateway API / Kong / External-DNS | Nginx Ingress |
| **Scaling** | Karpenter / Cluster Autoscaler | KEDA | - |
| **Secrets** | Vault / VSO / ESO / Cert-Manager | ESO | - |
| **Data** | Redis, Kafka | Redis, RabbitMQ, Neo4j, ChromaDB, Qdrant | Redis, RabbitMQ |
| **Messaging** | Kafka | Strimzi Kafka Operator, Kafka UI | RabbitMQ |
| **IAM/SSO** | - | - | Keycloak |
| **Storage** | - | - | MinIO |
| **CI/CD** | GitHub Actions | CloudBuild | GitHub Actions |
| **Legacy CI/CD** | Jenkins (ECS) | - | - |

---

**Created:** 2024-12-24
**Last Updated:** 2026-03-17
**Purpose:** Reusable DevOps knowledge library - Helm charts, Terraform modules, CI/CD templates across AWS / GCP / VNG Cloud
