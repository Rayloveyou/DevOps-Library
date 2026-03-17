# Redis

Redis standalone deployed via Bitnami Helm chart.

## Chart

```
helm repo add bitnami https://charts.bitnami.com/bitnami
```

## Install

### STG

```bash
helm install redis bitnami/redis \
  --namespace application \
  --create-namespace \
  -f overrides/stg.yaml
```

### Upgrade

```bash
helm upgrade redis bitnami/redis \
  --namespace application \
  -f overrides/stg.yaml
```

## Get Password

```bash
export REDIS_PASSWORD=$(kubectl get secret redis -n application -o jsonpath="{.data.redis-password}" | base64 -d)
echo $REDIS_PASSWORD
```

## Connection

```
Host: redis-master.application.svc.cluster.local
Port: 6379
```
