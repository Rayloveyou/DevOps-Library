# cert-manager

Automatically provision and manage TLS certificates in Kubernetes.

- Chart: `jetstack/cert-manager`
- Version: `v1.18.2`
- App Version: `v1.18.2`
- Repo: https://github.com/cert-manager/cert-manager

## Prerequisites

```console
helm repo add jetstack https://charts.jetstack.io
helm repo update
```

## Install

**Staging:**
```console
helm upgrade --install cert-manager jetstack/cert-manager \
  --version v1.18.2 \
  -f infra/cert-manager/overrides/stg.yaml \
  -n cert-manager --create-namespace
```

**Production:**
```console
helm upgrade --install cert-manager jetstack/cert-manager \
  --version v1.18.2 \
  -f infra/cert-manager/overrides/prod.yaml \
  -n cert-manager --create-namespace
```

## Uninstall

```console
helm uninstall cert-manager -n cert-manager
```
