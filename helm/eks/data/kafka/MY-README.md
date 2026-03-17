# Kafka - EKS

Bitnami Kafka chart for Amazon EKS (KRaft mode - no Zookeeper).

## Structure

```
kafka/
├── Chart.yaml
├── templates/
├── charts/
├── values.yaml
└── overrides/values.yaml
```

## Source

| Chart | Version | App Version |
|-------|---------|-------------|
| kafka | 32.4.3 | 4.0.0 |

**Repository**: https://github.com/bitnami/charts/tree/main/bitnami/kafka

## Architecture

Kafka 4.0+ uses **KRaft** mode (no Zookeeper required):

```
┌─────────────────────────────────────────────┐
│              Kafka Cluster                  │
│                                             │
│   ┌───────────┐ ┌───────────┐ ┌───────────┐ │
│   │Controller │ │Controller │ │Controller │ │
│   │    #0     │ │    #1     │ │    #2     │ │
│   └───────────┘ └───────────┘ └───────────┘ │
│                                             │
│   ┌───────────┐ ┌───────────┐ ┌───────────┐ │
│   │  Broker   │ │  Broker   │ │  Broker   │ │
│   │    #0     │ │    #1     │ │    #2     │ │
│   └───────────┘ └───────────┘ └───────────┘ │
└─────────────────────────────────────────────┘
```

## Installation

```bash
kubectl create namespace kafka

helm install kafka ./kafka \
    -n kafka \
    -f overrides/values.yaml
```

## Usage

### Bootstrap Server
```
kafka.kafka.svc.cluster.local:9092
```

### Create Topic
```bash
kubectl exec -n kafka kafka-broker-0 -- \
    kafka-topics.sh --create \
    --bootstrap-server kafka:9092 \
    --topic my-topic \
    --partitions 3 \
    --replication-factor 2
```

### Produce Messages
```bash
kubectl exec -it -n kafka kafka-broker-0 -- \
    kafka-console-producer.sh \
    --bootstrap-server kafka:9092 \
    --topic my-topic
```

### Consume Messages
```bash
kubectl exec -it -n kafka kafka-broker-0 -- \
    kafka-console-consumer.sh \
    --bootstrap-server kafka:9092 \
    --topic my-topic \
    --from-beginning
```

### From Application
```yaml
env:
  - name: KAFKA_BOOTSTRAP_SERVERS
    value: kafka.kafka.svc.cluster.local:9092
```

## Deployment Modes

### Production (Separate Controllers & Brokers)
```yaml
controller:
  replicaCount: 3
broker:
  replicaCount: 3
```

### Development (Combined Mode)
```yaml
controller:
  replicaCount: 0
broker:
  replicaCount: 0
combinedMode:
  enabled: true
  replicaCount: 3
```

## Troubleshooting

```bash
# Check pods
kubectl get pods -n kafka

# Check broker logs
kubectl logs -n kafka -l app.kubernetes.io/component=broker

# Check controller logs
kubectl logs -n kafka -l app.kubernetes.io/component=controller

# List topics
kubectl exec -n kafka kafka-broker-0 -- \
    kafka-topics.sh --list --bootstrap-server kafka:9092

# Describe topic
kubectl exec -n kafka kafka-broker-0 -- \
    kafka-topics.sh --describe --bootstrap-server kafka:9092 --topic my-topic
```
