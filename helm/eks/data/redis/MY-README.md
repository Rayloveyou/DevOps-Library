# Redis - EKS

Bitnami Redis chart for Amazon EKS.

## Structure

```
redis/
├── Chart.yaml
├── templates/
├── charts/
├── values.yaml
└── overrides/values.yaml
```

## Source
  
| Chart | Version | App Version |
|-------|---------|-------------|
| redis | 22.0.7 | 8.2.1 |

**Repository**: https://github.com/bitnami/charts/tree/main/bitnami/redis

## Architecture Modes

| Mode | Use Case | Config |
|------|----------|--------|
| standalone | Dev/Small workloads | `architecture: standalone` |
| replication | Production HA | `architecture: replication` |

## Installation

```bash
kubectl create namespace redis

helm install redis ./redis \
    -n redis \
    -f overrides/values.yaml
```

## Usage

### Connection String
```bash
# Get password
kubectl get secret -n redis redis -o jsonpath='{.data.redis-password}' | base64 -d

# Connect
redis-cli -h redis-master.redis.svc.cluster.local -a <password>
```

### From Application
```yaml
env:
  - name: REDIS_HOST
    value: redis-master.redis.svc.cluster.local
  - name: REDIS_PORT
    value: "6379"
  - name: REDIS_PASSWORD
    valueFrom:
      secretKeyRef:
        name: redis
        key: redis-password
```

## Production Recommendations

### High Availability
```yaml
architecture: replication
replica:
  replicaCount: 3
sentinel:
  enabled: true
  quorum: 2
```

### External Access (if needed)
```yaml
master:
  service:
    type: LoadBalancer
    annotations:
      service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
      service.beta.kubernetes.io/aws-load-balancer-scheme: "internal"
```

## Troubleshooting

```bash
# Check pods
kubectl get pods -n redis

# Check logs
kubectl logs -n redis -l app.kubernetes.io/name=redis

# Test connection
kubectl run redis-test --rm -it --image=redis:alpine -- redis-cli -h redis-master.redis.svc.cluster.local -a <password> ping
```
