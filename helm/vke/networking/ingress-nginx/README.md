# ingress-nginx

Ingress controller for Kubernetes using NGINX as a reverse proxy and load balancer.

- Chart: `ingress-nginx/ingress-nginx`
- Version: `4.13.2`
- App Version: `1.13.2`
- Repo: https://github.com/kubernetes/ingress-nginx

## Prerequisites

```console
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
```

## Install

**Staging:**
```console
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --version 4.13.2 \
  -f infra/ingress-nginx/overrides/stg.yaml \
  -n ingress-nginx --create-namespace
```

**Production:**
```console
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --version 4.13.2 \
  -f infra/ingress-nginx/overrides/prod.yaml \
  -n ingress-nginx --create-namespace
```

## Uninstall

```console
helm uninstall ingress-nginx -n ingress-nginx
```
