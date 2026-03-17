# ArgoCD Helm Chart (EKS)

Official **argo-cd** chart v8.3.0 (ArgoCD v3.1.0)

## Source

- Chart: https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd
- Version: 8.3.0

## Structure

```
argocd/
├── Chart.yaml           # Chart metadata
├── Chart.lock           # Dependency lock
├── values.yaml          # Default values - DO NOT EDIT
├── overrides/
│   └── values.yaml      # YOUR CUSTOMIZATIONS HERE
├── charts/
│   └── redis-ha/        # Redis HA dependency
└── templates/           # K8s resource templates
```

## Installation

```bash
# Install
helm install argocd . -n argocd --create-namespace -f overrides/values.yaml

# Upgrade
helm upgrade argocd . -n argocd -f overrides/values.yaml

# Uninstall
helm uninstall argocd -n argocd
```

## Post-Install

```bash
# Get admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Access via Ingress: https://argocd.example.com
# Username: admin
```

## Configuration

Edit `overrides/values.yaml`. Key settings:

| Setting | Description |
|---------|-------------|
| `server.ingress.hostname` | Your ArgoCD domain |
| `server.ingress.ingressClassName` | nginx, alb, etc. |
| `server.ingress.tls` | Enable HTTPS |
| `configs.params.server.insecure` | true if TLS at LB |
| `redis-ha.enabled` | HA mode for production |

## Learn More

See [ArgoCD Learning Notes](../../../../docs/argocd-learning-notes.md)
