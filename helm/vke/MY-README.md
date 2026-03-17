# Helm Charts - VKE (VNG Kubernetes Engine)

## Overview

Helm charts, overrides, and templates collected from the SWAT-MedAI project running on VNG Cloud VKS (VKE). All sensitive values (passwords, tokens, IPs, registry credentials) have been replaced with `<PLACEHOLDER>` patterns.

**Source project:** SWAT-MedAI (SotaRIS - Radiology Information System)
**Collection date:** 2026-03-17

---

## Directory Structure

```
vke/
├── gitops/
│   ├── argocd/          # ArgoCD Helm chart wrapper + VKE overrides
│   └── argocd-app/      # App-of-apps pattern: deploys all ArgoCD Applications
├── observability/
│   ├── monitoring/      # kube-prometheus-stack overrides (prod + stg)
│   ├── logging/         # Loki (S3/MinIO backend) + Promtail overrides
│   └── tracing/         # OpenTelemetry Collector + Tempo Distributed overrides
├── networking/
│   ├── ingress-nginx/   # ingress-nginx overrides with VNG Cloud VLB integration
│   └── cert-manager/    # cert-manager overrides
├── data/
│   ├── redis/           # Redis standalone overrides (Bitnami)
│   └── rabbitmq/        # RabbitMQ Cluster Operator + cluster instance
├── application/
│   └── sotaris/         # Generic frontend/backend app chart (reusable)
└── tools/
    ├── keycloak/        # Custom Keycloak Helm chart (full chart)
    └── minio/           # Custom MinIO Helm chart (full chart)
```

---

## gitops/argocd

**What:** ArgoCD deployment wrapper for VKE.
**Chart:** `argoproj/argo-cd` (upstream Helm chart)
**Override:** `overrides/values.yaml` - ingress, domain, tolerations for platform nodes.

**Usage:**
```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm upgrade --install argocd argo/argo-cd \
  -n platform --create-namespace \
  -f gitops/argocd/overrides/values.yaml
```

**Required substitutions in overrides:**
- `<YOUR_DOMAIN>` - your cluster domain
- `<ARGOCD_WEBHOOK_SECRET>` - GitHub webhook secret

---

## gitops/argocd-app

**What:** App-of-apps Helm chart. One `helm install` creates all ArgoCD `Application` CRDs for the entire platform.
**Pattern:** Loop over `.Values.apps` array, generate one `Application` per entry.

**Usage:**
```bash
helm upgrade --install argocd-apps ./gitops/argocd-app \
  -n platform \
  -f gitops/argocd-app/overrides/values.yaml
```

**Required substitutions in overrides:**
- `<YOUR_ORG>/<YOUR_GITOPS_REPO>` - your GitOps repository
- `<YOUR_PROJECT>` - ArgoCD project name
- `<STG_CLUSTER_API_ENDPOINT>` - staging cluster kube-apiserver URL

---

## observability/monitoring

**What:** kube-prometheus-stack (Prometheus + Grafana + AlertManager) override files.
**Chart:** `prometheus-community/kube-prometheus-stack`

**Usage:**
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace \
  -f observability/monitoring/kube-prometheus-stack/overrides/prod.yaml
```

**Required substitutions:**
- `<YOUR_STG_DOMAIN>` / `<YOUR_PROD_DOMAIN>` - ingress hostnames

---

## observability/logging

**What:** Loki (SingleBinary, S3/MinIO backend) + Promtail DaemonSet.
**Charts:** `grafana/loki`, `grafana/promtail`

**Key design decisions:**
- Loki uses MinIO (S3-compatible) for object storage, no local PVC.
- Promtail deployed as DaemonSet with tolerations for all node pools.
- TSDB schema v13 with 7-day retention.

**Required substitutions in loki overrides:**
- `<MINIO_SECRET_ACCESS_KEY>` - MinIO secret key
- `<MINIO_ACCESS_KEY_ID>` - MinIO access key

---

## observability/tracing

**What:** OpenTelemetry Collector (deployment mode) + Tempo Distributed.
**Charts:** `open-telemetry/opentelemetry-collector`, `grafana/tempo-distributed`

**Architecture:** Apps -> OTLP -> OTel Collector -> Tempo Distributor -> Tempo storage (MinIO)

---

## networking/ingress-nginx

**What:** ingress-nginx controller configured for VNG Cloud VLB (Load Balancer).
**Chart:** `ingress-nginx/ingress-nginx`

**VNG Cloud specific:** The controller `service.type: LoadBalancer` triggers VNG Cloud to provision a VLB. Use annotation `vks.vngcloud.vn/load-balancer-name` to name it.

**Required substitutions:**
- `<YOUR_LB_NAME>` - VNG Cloud Load Balancer name

---

## networking/cert-manager

**What:** cert-manager for automatic TLS via Let's Encrypt.
**Chart:** `jetstack/cert-manager`

After deploying, create ClusterIssuers:
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: <YOUR_EMAIL>
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
      - http01:
          ingress:
            class: nginx
```

---

## data/redis

**What:** Redis standalone (Bitnami chart) for application caching.
**Chart:** `bitnami/redis`

**Pattern:** `architecture: standalone`, auto-generated password stored in Kubernetes Secret.

---

## data/rabbitmq

**What:** RabbitMQ Cluster Operator + a 3-node RabbitMQ cluster.
**Chart:** `bitnami/rabbitmq-cluster-operator`

**Pattern:** `extraDeploy` creates `RabbitmqCluster`, `User`, `Permission`, and `Ingress` CRDs alongside the operator.

**Required substitutions:**
- `<RABBITMQ_GUEST_PASSWORD>` - default user password
- `<RABBITMQ_ADMIN_PASSWORD>` - admin user password
- `<YOUR_DOMAIN>` - rabbitmq management UI hostname

---

## application/sotaris

**What:** Generic reusable Helm chart for frontend/lightweight backend services on VKE.
**Pattern:** Deployment + Service + Ingress + HPA + imagePullSecret (VCR).

**Reuse:** Copy this chart as a starting point for any new service. Override `image.repository`, `service.port`, `ingress.hosts`.

---

## tools/keycloak

**What:** Custom Keycloak Helm chart (full chart, not wrapper).
**Key features:**
- Loads realm config from ConfigMap (no manual realm import)
- Supports VCR imagePullSecret
- PVCs for realm data and themes

**Required substitutions in overrides:**
- `<YOUR_REGISTRY>`, `<YOUR_REGISTRY_USERNAME>`, `<YOUR_REGISTRY_PASSWORD>`
- `<KC_ADMIN_PASSWORD>`, `<KC_DB_USERNAME>`, `<KC_DB_PASSWORD>`
- `<YOUR_POSTGRES_HOST>`, `<YOUR_DOMAIN>`

---

## tools/minio

**What:** Custom MinIO Helm chart for S3-compatible object storage.
**Usage in SWAT-MedAI:** Backend for Loki logs, Tempo traces, DICOM file storage.

**Required substitutions in overrides:**
- `<MINIO_ROOT_USER>`, `<MINIO_ROOT_PASSWORD>`
- `<YOUR_REGISTRY>`, `<YOUR_DOMAIN>`

---

## Global Patterns

### Node Affinity (3 pools)
All charts use this pattern for node scheduling:
```yaml
nodeSelector:
  type: <platform|app|tool>
tolerations:
  - key: dedicated
    operator: Equal
    value: <platform|app|tool>
    effect: NoSchedule
```

### Storage Class
All persistent volumes use `retain-storage-class` - a custom StorageClass backed by VNG Cloud block storage with `reclaimPolicy: Retain`.

### Image Pull from VCR
All private images pulled from `vcr.vngcloud.vn/<project-id>/<image-name>`. Auth via `kubernetes.io/dockerconfigjson` Secrets.

### Auto-reload on ConfigMap changes
`reloader.stakater.com/auto: "true"` annotation on pods triggers rolling restarts when ConfigMap/Secret changes (requires Reloader operator).
