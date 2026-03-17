# ArgoCD Apps Chart

Declarative management of ArgoCD Applications.

## Usage

Define apps in `values.yaml`:

```yaml
applications:
  my-app:
    project: default
    source:
      repoURL: 'https://github.com/...'
      path: helm/my-app
    destination:
      server: https://kubernetes.default.svc
      namespace: my-namespace
    syncPolicy:
      automated:
        selfHeal: true
```

## Install

```bash
helm install argocd-apps . -n argocd
```

## App of Apps Pattern

This chart manages ArgoCD Applications declaratively. When you add/remove apps from `values.yaml`, ArgoCD automatically creates/removes them.

## Learn More

See [ArgoCD Learning Notes](../../../docs/argocd-learning-notes.md)
