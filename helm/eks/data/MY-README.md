# Data - EKS

Data stores and message brokers for Amazon EKS.

## Structure

```
data/
├── redis/      # In-memory cache & data store
├── kafka/      # Event streaming platform
└── MY-README.md
```

## Charts

| Chart | Version | Description |
|-------|---------|-------------|
| redis | 22.0.7 | Redis key-value store (Bitnami) |
| kafka | 32.4.3 | Apache Kafka streaming (Bitnami, KRaft) |

## Quick Install

### Redis
```bash
kubectl create namespace redis
helm install redis ./redis -n redis -f redis/overrides/values.yaml
```

### Kafka
```bash
kubectl create namespace kafka
helm install kafka ./kafka -n kafka -f kafka/overrides/values.yaml
```

## EKS Storage

All charts use **gp3** storage class by default:
- Better price/performance than gp2
- Baseline 3,000 IOPS and 125 MB/s throughput
- Suitable for most data workloads

For high-performance needs, consider **io2** or **io1** storage classes.
