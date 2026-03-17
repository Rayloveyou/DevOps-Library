# Loki Stack on EKS

Log aggregation for Kubernetes. View logs in Grafana alongside metrics!

## What's Included?

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         LOKI STACK                                      │
│                                                                         │
│  ┌───────────────┐                    ┌───────────────┐                │
│  │   Promtail    │ ────logs────────►  │     Loki      │                │
│  │  (DaemonSet)  │                    │   (storage)   │                │
│  │               │                    │               │                │
│  │ Runs on each  │                    │  Time-series  │                │
│  │ node, collects│                    │  log database │                │
│  │ container logs│                    │               │                │
│  └───────────────┘                    └───────────────┘                │
│                                              │                          │
│                                              ▼                          │
│                                    ┌───────────────┐                   │
│                                    │   Grafana     │                   │
│                                    │ (from kube-   │                   │
│                                    │  prometheus)  │                   │
│                                    └───────────────┘                   │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

- `kube-prometheus-stack` installed (for Grafana)
- EKS cluster with gp3 storage class

---

## Step 1: Install

```bash
# Add Helm repo
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Create namespace (or use existing monitoring namespace)
kubectl create namespace monitoring

# Install Loki Stack
helm upgrade --install loki grafana/loki-stack \
  -n monitoring \
  -f overrides/values.yaml

# Verify
kubectl get pods -n monitoring -l app=loki
kubectl get pods -n monitoring -l app=promtail
```

---

## Step 2: Add Loki as Grafana Data Source

### Option 1: Via Grafana UI

1. Open Grafana (http://localhost:3000)
2. Go to Configuration → Data Sources → Add data source
3. Select "Loki"
4. URL: `http://loki:3100`
5. Click "Save & Test"

### Option 2: Via kube-prometheus-stack values

```yaml
# kube-prometheus-stack/overrides/values.yaml
grafana:
  additionalDataSources:
    - name: Loki
      type: loki
      url: http://loki:3100
      access: proxy
      isDefault: false
```

---

## Step 3: Query Logs in Grafana

### Explore Logs

1. Go to Grafana → Explore
2. Select "Loki" data source
3. Use LogQL to query:

```logql
# All logs from a namespace
{namespace="myapp"}

# Logs from specific pod
{namespace="myapp", pod=~"myapp-.*"}

# Filter by container
{namespace="myapp", container="myapp"}

# Search text
{namespace="myapp"} |= "error"

# Regex search
{namespace="myapp"} |~ "(?i)exception"

# Parse JSON logs
{namespace="myapp"} | json | level="error"
```

### Common Queries

```logql
# Error logs across cluster
{job="monitoring/promtail"} |= "error"

# Logs with HTTP status 500
{namespace="myapp"} | json | status_code >= 500

# Rate of errors
sum(rate({namespace="myapp"} |= "error" [5m]))

# Top 10 pods by log volume
topk(10, sum(rate({namespace="myapp"}[5m])) by (pod))
```

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│  Node 1              Node 2              Node 3                         │
│  ┌─────────┐         ┌─────────┐         ┌─────────┐                   │
│  │Promtail │         │Promtail │         │Promtail │                   │
│  │DaemonSet│         │DaemonSet│         │DaemonSet│                   │
│  └────┬────┘         └────┬────┘         └────┬────┘                   │
│       │                   │                   │                         │
│       └───────────────────┼───────────────────┘                         │
│                           │                                             │
│                           ▼                                             │
│                    ┌─────────────┐                                      │
│                    │    Loki     │                                      │
│                    │  (storage)  │                                      │
│                    │             │                                      │
│                    │  EBS gp3    │                                      │
│                    │   50Gi      │                                      │
│                    └─────────────┘                                      │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Log Retention

Default: 7 days (168h)

Change in `overrides/values.yaml`:

```yaml
loki:
  config:
    limits_config:
      retention_period: 336h  # 14 days
    table_manager:
      retention_period: 336h
```

---

## Scaling for Production

For high-volume logs, consider:

1. **Loki Simple Scalable** mode (separate read/write)
2. **S3 storage** instead of filesystem
3. **Multiple Loki replicas**

```yaml
# S3 storage example
loki:
  config:
    storage_config:
      aws:
        s3: s3://region/bucket-name
        bucketnames: loki-chunks
      boltdb_shipper:
        shared_store: s3
```

---

## Troubleshooting

```bash
# Check Loki logs
kubectl logs -n monitoring -l app=loki

# Check Promtail logs
kubectl logs -n monitoring -l app=promtail

# Verify Promtail is collecting logs
kubectl exec -n monitoring -l app=promtail -- promtail --version

# Test Loki API
kubectl port-forward svc/loki -n monitoring 3100:3100
curl http://localhost:3100/ready
curl http://localhost:3100/metrics
```
