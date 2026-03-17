# Prometheus Blackbox Exporter on EKS

Monitor external endpoints (HTTP, TCP, ICMP) and detect downtime!

## What Does It Do?

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    BLACKBOX EXPORTER                                    │
│                                                                         │
│  Probes external endpoints and reports to Prometheus:                   │
│                                                                         │
│  ┌─────────────┐     probe      ┌─────────────┐                        │
│  │  Blackbox   │ ──────────────►│  Your App   │                        │
│  │  Exporter   │                │  (external) │                        │
│  └─────────────┘                └─────────────┘                        │
│        │                                                                │
│        │ metrics                                                        │
│        ▼                                                                │
│  ┌─────────────┐                ┌─────────────┐                        │
│  │ Prometheus  │───────────────►│ AlertManager│                        │
│  │  (scrape)   │  alert rules   │  (notify)   │                        │
│  └─────────────┘                └─────────────┘                        │
│                                                                         │
│  Probe Types:                                                           │
│  • HTTP/HTTPS - Check web endpoints                                     │
│  • TCP - Check if port is open                                          │
│  • ICMP - Ping check                                                    │
│  • DNS - DNS resolution check                                           │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

- `kube-prometheus-stack` installed

---

## Step 1: Install

```bash
# Add Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Blackbox Exporter
helm upgrade --install blackbox-exporter prometheus-community/prometheus-blackbox-exporter \
  -n monitoring \
  -f overrides/values.yaml

# Verify
kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus-blackbox-exporter
```

---

## Step 2: Configure Targets

Edit `overrides/values.yaml`:

```yaml
serviceMonitor:
  targets:
    # Frontend
    - name: myapp-frontend
      url: https://myapp.example.com

    # Backend API health
    - name: myapp-api
      url: https://api.myapp.example.com/health

    # External dependencies
    - name: stripe-api
      url: https://api.stripe.com/v1/health
    - name: aws-s3
      url: https://s3.amazonaws.com
```

Apply changes:

```bash
helm upgrade blackbox-exporter prometheus-community/prometheus-blackbox-exporter \
  -n monitoring \
  -f overrides/values.yaml
```

---

## Step 3: Create Alert Rules

```yaml
# prometheus-rules.yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: blackbox-alerts
  namespace: monitoring
  labels:
    release: prometheus-stack
spec:
  groups:
    - name: blackbox.rules
      rules:
        # Endpoint down
        - alert: EndpointDown
          expr: probe_success == 0
          for: 2m
          labels:
            severity: critical
          annotations:
            summary: "Endpoint {{ $labels.instance }} is down"
            description: "{{ $labels.instance }} has been down for more than 2 minutes."

        # Slow response
        - alert: SlowResponse
          expr: probe_http_duration_seconds > 5
          for: 5m
          labels:
            severity: warning
          annotations:
            summary: "Slow response from {{ $labels.instance }}"
            description: "Response time is {{ $value | humanizeDuration }}"

        # SSL certificate expiring
        - alert: SSLCertExpiringSoon
          expr: probe_ssl_earliest_cert_expiry - time() < 86400 * 14
          for: 1h
          labels:
            severity: warning
          annotations:
            summary: "SSL cert expiring soon for {{ $labels.instance }}"
            description: "SSL certificate expires in {{ $value | humanizeDuration }}"

        # SSL certificate expired
        - alert: SSLCertExpired
          expr: probe_ssl_earliest_cert_expiry - time() < 0
          for: 0m
          labels:
            severity: critical
          annotations:
            summary: "SSL cert EXPIRED for {{ $labels.instance }}"
```

```bash
kubectl apply -f prometheus-rules.yaml
```

---

## Available Metrics

| Metric | Description |
|--------|-------------|
| `probe_success` | 1 if probe succeeded, 0 otherwise |
| `probe_http_status_code` | HTTP status code |
| `probe_http_duration_seconds` | Total time for HTTP request |
| `probe_http_content_length` | Response body length |
| `probe_ssl_earliest_cert_expiry` | SSL cert expiry timestamp |
| `probe_dns_lookup_time_seconds` | DNS lookup duration |
| `probe_ip_protocol` | IP protocol used (4 or 6) |

---

## Grafana Dashboard

Import dashboard ID: **7587** (Prometheus Blackbox Exporter)

Or create panels:

```promql
# Uptime percentage (last 24h)
avg_over_time(probe_success[24h]) * 100

# Response time
probe_http_duration_seconds

# SSL days until expiry
(probe_ssl_earliest_cert_expiry - time()) / 86400
```

---

## Probe Modules

### HTTP Probe (default)

```yaml
config:
  modules:
    http_2xx:
      prober: http
      timeout: 10s
      http:
        valid_status_codes: [200, 201, 202, 204]
        follow_redirects: true
```

### TCP Probe

```yaml
config:
  modules:
    tcp_connect:
      prober: tcp
      timeout: 5s
```

Usage:

```yaml
serviceMonitor:
  targets:
    - name: database
      url: db.example.com:5432
      module: tcp_connect
```

### ICMP Probe (Ping)

```yaml
config:
  modules:
    icmp:
      prober: icmp
      timeout: 5s
```

Note: ICMP requires `NET_RAW` capability:

```yaml
securityContext:
  capabilities:
    add: ["NET_RAW"]
```

---

## Troubleshooting

```bash
# Check blackbox exporter logs
kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus-blackbox-exporter

# Test probe manually
kubectl port-forward svc/blackbox-exporter-prometheus-blackbox-exporter -n monitoring 9115:9115

# HTTP probe
curl "http://localhost:9115/probe?target=https://google.com&module=http_2xx"

# Check metrics
curl http://localhost:9115/metrics

# Verify ServiceMonitor
kubectl get servicemonitor -n monitoring
```
