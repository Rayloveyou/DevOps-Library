# Kube-Prometheus-Stack on EKS

Complete monitoring stack for Kubernetes. **One chart to rule them all!**

## What's Included?

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    KUBE-PROMETHEUS-STACK (ALL-IN-ONE)                   │
│                                                                         │
│  ┌─────────────────────────────────────────────────────────────────┐   │
│  │  PROMETHEUS OPERATOR (auto-installed)                            │   │
│  │  • Manages Prometheus, AlertManager, ThanosRuler via CRDs       │   │
│  │  • ServiceMonitor, PodMonitor, PrometheusRule CRDs              │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                                                         │
│  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐               │
│  │  Prometheus   │  │ AlertManager  │  │   Grafana     │               │
│  │  (metrics)    │  │  (alerts)     │  │ (dashboards)  │               │
│  └───────────────┘  └───────────────┘  └───────────────┘               │
│                                                                         │
│  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐               │
│  │ kube-state-   │  │ node-exporter │  │ 100+ default  │               │
│  │ metrics       │  │ (host stats)  │  │ dashboards    │               │
│  └───────────────┘  └───────────────┘  └───────────────┘               │
└─────────────────────────────────────────────────────────────────────────┘
```

**You only need to install this ONE chart!** Prometheus Operator is included.

---

## Components Explained

| Component | Purpose |
|-----------|---------|
| **Prometheus Operator** | Manages Prometheus via CRDs (ServiceMonitor, PodMonitor, PrometheusRule) |
| **Prometheus** | Time-series database for metrics |
| **AlertManager** | Routes alerts to Slack, Email, PagerDuty, etc. |
| **Grafana** | Dashboards and visualization |
| **kube-state-metrics** | Exposes K8s object states (pods, deployments, nodes) |
| **node-exporter** | Exposes host-level metrics (CPU, RAM, disk, network) |

---

## Step 1: Install

```bash
# Add Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Create namespace
kubectl create namespace monitoring

# Install (single command - deploys EVERYTHING)
helm upgrade --install prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  -f overrides/values.yaml

# Verify all pods
kubectl get pods -n monitoring
# NAME                                                     READY   STATUS
# alertmanager-prometheus-stack-xxx-0                      2/2     Running
# prometheus-prometheus-stack-xxx-prometheus-0             2/2     Running
# prometheus-stack-grafana-xxx                             3/3     Running
# prometheus-stack-kube-state-metrics-xxx                  1/1     Running
# prometheus-stack-prometheus-node-exporter-xxx            1/1     Running
# prometheus-stack-operator-xxx                            1/1     Running
```

---

## Step 2: Access UIs

### Grafana (Dashboards)

```bash
# Port forward
kubectl port-forward svc/prometheus-stack-grafana -n monitoring 3000:80

# Open http://localhost:3000
# Login: admin / admin (change in production!)
```

### Prometheus (Metrics Query)

```bash
kubectl port-forward svc/prometheus-stack-prometheus -n monitoring 9090:9090

# Open http://localhost:9090
```

### AlertManager (Alert Management)

```bash
kubectl port-forward svc/prometheus-stack-alertmanager -n monitoring 9093:9093

# Open http://localhost:9093
```

---

## Step 3: Monitor Your Applications

### 3.1 Using ServiceMonitor (Recommended)

ServiceMonitor tells Prometheus to scrape metrics from your service:

```yaml
# service-monitor.yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: myapp-monitor
  namespace: myapp
  labels:
    release: prometheus-stack  # Must match Prometheus selector
spec:
  selector:
    matchLabels:
      app: myapp  # Select services with this label
  endpoints:
    - port: metrics  # Service port name
      path: /metrics  # Metrics endpoint
      interval: 30s
```

```bash
kubectl apply -f service-monitor.yaml

# Verify in Prometheus UI → Status → Targets
# Should see myapp-monitor target
```

### 3.2 Using PodMonitor (for pods without services)

```yaml
# pod-monitor.yaml
apiVersion: monitoring.coreos.com/v1
kind: PodMonitor
metadata:
  name: myapp-pods
  namespace: myapp
spec:
  selector:
    matchLabels:
      app: myapp
  podMetricsEndpoints:
    - port: metrics
      path: /metrics
```

### 3.3 Application Requirements

Your app must expose metrics endpoint:

```
GET /metrics

# Response (Prometheus format):
http_requests_total{method="GET",status="200"} 1234
http_request_duration_seconds_bucket{le="0.1"} 500
process_cpu_seconds_total 45.2
```

Popular libraries:
- **Node.js**: `prom-client`
- **Python**: `prometheus_client`
- **Go**: `prometheus/client_golang`
- **Java**: `micrometer`

---

## Step 4: Create Alerts

### 4.1 PrometheusRule CRD

```yaml
# prometheus-rules.yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: myapp-alerts
  namespace: monitoring
  labels:
    release: prometheus-stack
spec:
  groups:
    - name: myapp.rules
      rules:
        # High error rate
        - alert: HighErrorRate
          expr: |
            sum(rate(http_requests_total{status=~"5.."}[5m]))
            / sum(rate(http_requests_total[5m])) > 0.05
          for: 5m
          labels:
            severity: critical
          annotations:
            summary: "High error rate on {{ $labels.service }}"
            description: "Error rate is {{ $value | humanizePercentage }}"

        # Pod not ready
        - alert: PodNotReady
          expr: kube_pod_status_ready{condition="false"} == 1
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "Pod {{ $labels.pod }} not ready"

        # High memory usage
        - alert: HighMemoryUsage
          expr: |
            container_memory_usage_bytes{container!=""}
            / container_spec_memory_limit_bytes > 0.9
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "High memory usage on {{ $labels.pod }}"
```

### 4.2 AlertManager Config (Slack Example)

Update `values.yaml`:

```yaml
alertmanager:
  config:
    global:
      slack_api_url: 'https://hooks.slack.com/services/xxx/xxx/xxx'
    route:
      group_by: ['alertname', 'namespace']
      receiver: 'slack-notifications'
      routes:
        - match:
            severity: critical
          receiver: 'slack-critical'
    receivers:
      - name: 'slack-notifications'
        slack_configs:
          - channel: '#monitoring'
            send_resolved: true
            title: '[{{ .Status | toUpper }}] {{ .CommonLabels.alertname }}'
            text: '{{ range .Alerts }}{{ .Annotations.description }}{{ end }}'
      - name: 'slack-critical'
        slack_configs:
          - channel: '#alerts-critical'
            send_resolved: true
```

---

## Pre-installed Dashboards

Grafana comes with 100+ dashboards out of the box:

| Dashboard | Description |
|-----------|-------------|
| Kubernetes / Compute Resources / Cluster | Cluster-wide CPU/Memory |
| Kubernetes / Compute Resources / Namespace | Per-namespace resources |
| Kubernetes / Compute Resources / Pod | Per-pod resources |
| Node Exporter / Nodes | Host-level metrics |
| CoreDNS | DNS query metrics |
| API Server | Kubernetes API metrics |

---

## Architecture Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         MONITORING FLOW                                  │
│                                                                         │
│  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐               │
│  │    Apps     │     │  Exporters  │     │ Prometheus  │               │
│  │  /metrics   │────►│ node/kube   │────►│   scrapes   │               │
│  └─────────────┘     └─────────────┘     └─────────────┘               │
│                                                 │                       │
│                                    ┌────────────┼────────────┐         │
│                                    ▼            ▼            ▼         │
│                            ┌───────────┐ ┌───────────┐ ┌───────────┐  │
│                            │  Grafana  │ │ AlertMgr  │ │  Storage  │  │
│                            │ dashboards│ │  → Slack  │ │   (EBS)   │  │
│                            └───────────┘ └───────────┘ └───────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Storage Considerations

Default config uses EBS gp3:
- Prometheus: 50Gi
- AlertManager: 5Gi
- Grafana: 10Gi

For high-cardinality metrics, consider:
- Increase retention period
- Use Thanos/Cortex for long-term storage
- Configure remote_write to S3

---

## Troubleshooting

```bash
# Check operator logs
kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus-operator

# Check Prometheus logs
kubectl logs -n monitoring prometheus-prometheus-stack-kube-prometheus-0

# Check targets in Prometheus UI
# http://localhost:9090/targets

# Check ServiceMonitor discovered
kubectl get servicemonitor -A

# Check PrometheusRule loaded
kubectl get prometheusrule -A
```

---

## Integration with Loki (Logs)

Add Loki as data source in Grafana:

```yaml
# In values.yaml
grafana:
  additionalDataSources:
    - name: Loki
      type: loki
      url: http://loki:3100
      access: proxy
```

See `loki/` folder for log aggregation setup.
