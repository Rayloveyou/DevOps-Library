# ArgoCD Helm Chart

Official **argo-cd** chart v7.7.10 (ArgoCD v2.13.2)

## Source

- Chart: https://github.com/argoproj/argo-helm/tree/main/charts/argo-cd
- Pulled via: `helm pull argo-cd --repo https://argoproj.github.io/argo-helm --version 7.7.10 --untar`

## Structure

```
argocd/
├── Chart.yaml           # Chart metadata
├── Chart.lock           # Dependency lock
├── values.yaml          # Default values - DO NOT EDIT
├── values.override.yaml # YOUR CUSTOMIZATIONS
├── charts/
│   └── redis-ha/        # Redis HA dependency (extracted)
└── templates/           # K8s resource templates
```

## Installation

```bash
# Install with custom values
helm install argocd . -n argocd --create-namespace -f values.override.yaml

# Upgrade
helm upgrade argocd . -n argocd -f values.override.yaml

# Uninstall
helm uninstall argocd -n argocd
```

## Post-Install

```bash
# Get admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Port forward to UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Access: https://localhost:8080
# Username: admin
```

## Customization

Edit `values.override.yaml` only. Key settings:

| Setting | Description |
|---------|-------------|
| `server.ingress` | External access config |
| `configs.cm` | User accounts, sync timeout |
| `configs.rbac` | User permissions |
| `configs.params.server.insecure` | Set true if behind TLS LB |
| `redis-ha.enabled` | HA mode for production |

## Upgrade Chart Version

```bash
# Pull new version
helm pull argo-cd --repo https://argoproj.github.io/argo-helm --version <NEW> --untar

# Update dependencies
helm dependency update .

# Remove .tgz files
rm -f charts/*.tgz
```

## Learn More

See [ArgoCD Learning Notes](../../../../docs/argocd-learning-notes.md)
