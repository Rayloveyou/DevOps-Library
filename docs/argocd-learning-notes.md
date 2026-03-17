# ArgoCD Learning Notes

## What is ArgoCD?

**ArgoCD** = GitOps continuous delivery tool for Kubernetes

Core concept: **Git as Single Source of Truth**
- Desired state defined in Git
- ArgoCD ensures cluster state matches Git
- Auto-sync or manual sync options

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                        ArgoCD                                │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐ │
│  │ API Server  │  │ Repo Server │  │ Application         │ │
│  │ (UI + API)  │  │ (Git sync)  │  │ Controller          │ │
│  └─────────────┘  └─────────────┘  └─────────────────────┘ │
│         │                │                    │             │
│         └────────────────┼────────────────────┘             │
│                          │                                   │
│                    ┌─────▼─────┐                            │
│                    │   Redis   │ (caching)                  │
│                    └───────────┘                            │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
              ┌────────────────────────┐
              │   Kubernetes Cluster   │
              └────────────────────────┘
```

**Components:**
1. **API Server** - Exposes UI and gRPC/REST API
2. **Repo Server** - Clones Git repos, generates manifests
3. **Application Controller** - Monitors apps, syncs to cluster
4. **Redis** - Caching layer (optional HA mode)

---

## Key Concepts

### 1. Application

ArgoCD Application = K8s resource pointing to Git source

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
spec:
  project: default                    # ArgoCD project
  source:
    repoURL: 'https://github.com/...' # Git repo
    targetRevision: main              # Branch/tag
    path: helm/my-app                 # Path in repo
    helm:
      valueFiles:
        - values.yaml
  destination:
    server: https://kubernetes.default.svc  # Target cluster
    namespace: my-namespace
  syncPolicy:
    automated:
      prune: false      # Delete resources not in Git
      selfHeal: true    # Auto-fix drift
    syncOptions:
      - CreateNamespace=true
```

### 2. Project

Logical grouping of applications with access control

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: my-project
spec:
  sourceRepos:
    - '*'                           # Allowed Git repos
  destinations:
    - namespace: 'my-namespace-*'   # Allowed namespaces
      server: https://k8s-api       # Allowed clusters
  clusterResourceWhitelist:
    - group: '*'
      kind: '*'
```

### 3. Sync Policy

| Setting | Description |
|---------|-------------|
| `automated` | Enable auto-sync from Git |
| `prune: true` | Delete resources removed from Git |
| `selfHeal: true` | Revert manual changes in cluster |
| `CreateNamespace=true` | Auto-create namespace |

---

## GitOps Workflow

```
Developer → Git Push → ArgoCD detects → Render manifests → Apply to K8s
                              ↑                                    │
                              └────────────────────────────────────┘
                                     (continuous reconciliation)
```

**Sync Process:**
1. ArgoCD polls Git (default: 3 minutes)
2. Compares desired (Git) vs actual (cluster)
3. Shows diff in UI
4. Syncs automatically or waits for manual trigger

---

## Helm Chart Structure (from notex-devops)

### argocd/ - The Server Chart

```
argocd/
├── Chart.yaml              # Chart metadata (v7.7.10, appVersion v2.13.2)
├── values.yaml             # Default configuration
├── values.override.yaml    # Custom overrides
├── charts/
│   └── redis-ha/           # Redis HA dependency
└── templates/
    ├── argocd-server/      # API Server deployment
    ├── argocd-repo-server/ # Repo Server deployment
    ├── argocd-application-controller/  # Controller
    ├── argocd-configs/     # ConfigMaps
    ├── crds/               # CRDs installation
    └── ...
```

### argocd-apps/ - Application Registry

```
argocd-apps/
├── Chart.yaml
├── values.yaml             # All applications defined here!
└── templates/
    ├── applications.yaml   # Generates Application CRDs
    ├── projects.yaml       # Generates AppProject CRDs
    └── applicationsets.yaml
```

---

## Key Configuration Patterns

### 1. Multi-Cluster Deployment

```yaml
# Same namespace pattern
destination:
  server: https://kubernetes.default.svc  # Current cluster
  namespace: prod-app

# Remote cluster
destination:
  server: https://34.132.166.177          # Remote cluster IP
  namespace: staging-app
```

### 2. Environment Overrides

```yaml
source:
  path: helm/my-app
  helm:
    valueFiles:
      - values.yaml           # Base
      - overrides/prod.yaml   # Environment-specific
```

### 3. Node Placement

```yaml
# values.override.yaml
server:
  nodeSelector:
    instance_type: common
  tolerations:
    - key: "instance_type"
      operator: "Equal"
      value: "common"
      effect: "NoSchedule"
```

### 4. RBAC Configuration

```yaml
configs:
  rbac:
    policy.csv: |
      g, developer, role:readonly
      p, role:readonly, exec, create, */*, allow
    policy.default: role:readonly
  cm:
    accounts.developer: apiKey, login
    accounts.developer.enabled: "true"
```

---

## Best Practices (from notex-devops)

1. **Separate charts**: `argocd/` (server) vs `argocd-apps/` (applications)
2. **Use projects** to isolate teams/environments
3. **selfHeal: true** for production stability
4. **prune: false** to prevent accidental deletion
5. **HTTPRoute over Ingress** for modern Gateway API

---

## Common Operations

```bash
# Install ArgoCD
helm install argocd ./argocd -n argocd --create-namespace

# Get initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d

# Port forward UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# CLI login
argocd login localhost:8080

# Sync app manually
argocd app sync my-app

# Get app status
argocd app get my-app
```

---

## References

- Official docs: https://argo-cd.readthedocs.io
- Helm chart: https://github.com/argoproj/argo-helm
- Source: notex-devops/helm/argocd/

---

**Last Updated:** 2024-12-24
