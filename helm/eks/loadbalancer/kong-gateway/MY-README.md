# Kong Gateway - EKS

Kong Gateway with Gateway API and cert-manager for automatic SSL on Amazon EKS.

## Structure

```
kong-gateway/
├── kong/                     # Kong Gateway chart
│   ├── Chart.yaml
│   ├── templates/
│   ├── crds/
│   ├── values.yaml
│   └── overrides/values.yaml
├── cert-manager/             # SSL certificate management
│   ├── Chart.yaml
│   ├── templates/
│   ├── values.yaml
│   └── overrides/values.yaml
└── MY-README.md
```

## Source

| Chart | Version | App Version |
|-------|---------|-------------|
| kong | 3.0.1 | 3.9 |
| cert-manager | v1.18.2 | v1.18.2 |

## Architecture

```
Internet → NLB → Kong Gateway → Services
                     ↑
        cert-manager + Let's Encrypt
        (Gateway API for routing)
```

- Uses **Gateway API** (not legacy Ingress)
- SSL terminates at Kong Gateway
- cert-manager auto-issues/renews certificates
- Rich plugin ecosystem (rate limiting, auth, etc.)

## Why Gateway API?

| Feature | Ingress | Gateway API |
|---------|---------|-------------|
| Traffic splitting | Limited | Native support |
| Header-based routing | Annotations | Native |
| Cross-namespace | No | Yes (ReferenceGrant) |
| Multi-tenancy | Difficult | Built-in |

## Prerequisites

1. **AWS Load Balancer Controller** installed (see `../alb/`)
2. **Gateway API CRDs**

### Install Gateway API CRDs
```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.3.0/standard-install.yaml
```

## Installation

### Step 1: Install cert-manager
```bash
kubectl create namespace cert-manager

helm install cert-manager ./cert-manager \
    -n cert-manager \
    -f cert-manager/overrides/values.yaml
```

### Step 2: Create ClusterIssuer
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
      - http01:
          ingress:
            ingressClassName: kong
```

```bash
kubectl apply -f cluster-issuer.yaml
```

### Step 3: Install Kong Gateway
```bash
kubectl create namespace kong

helm install kong ./kong \
    -n kong \
    -f kong/overrides/values.yaml
```

### Step 4: Create GatewayClass & Gateway
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: kong
spec:
  controllerName: konghq.com/kic-gateway-controller
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kong
  namespace: kong
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
spec:
  gatewayClassName: kong
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: All
    - name: https
      protocol: HTTPS
      port: 443
      tls:
        mode: Terminate
        certificateRefs:
          - name: kong-tls
      allowedRoutes:
        namespaces:
          from: All
```

```bash
kubectl apply -f gateway.yaml
```

### Step 5: Get NLB DNS
```bash
kubectl get svc -n kong kong-kong-proxy \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

Point your domain to this NLB DNS.

## Usage

### Create HTTPRoute
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: my-app
  namespace: default
spec:
  parentRefs:
    - name: kong
      namespace: kong
  hostnames:
    - app.example.com
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /
      backendRefs:
        - name: my-app
          port: 80
```

### With Rate Limiting Plugin
```yaml
apiVersion: configuration.konghq.com/v1
kind: KongPlugin
metadata:
  name: rate-limit
plugin: rate-limiting
config:
  minute: 100
  policy: local
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: my-app
  annotations:
    konghq.com/plugins: rate-limit
spec:
  # ... same as above
```

## Kong vs Nginx

| Feature | Kong Gateway | Nginx Ingress |
|---------|--------------|---------------|
| API Gateway | Built-in | No |
| Plugins | 100+ | Limited |
| Rate limiting | Native | Annotation |
| Authentication | Built-in | External |
| Gateway API | Yes | No |
| Complexity | Higher | Lower |

## Troubleshooting

```bash
# Check Kong
kubectl get pods -n kong
kubectl logs -n kong -l app.kubernetes.io/name=kong

# Check Gateway
kubectl get gateway -n kong
kubectl describe gateway kong -n kong

# Check HTTPRoutes
kubectl get httproute -A

# Check cert-manager
kubectl get certificate -A
kubectl describe certificate <name>
```

## Sources

- [Kong Helm Charts](https://github.com/Kong/charts)
- [Kong Gateway Operator](https://docs.konghq.com/gateway-operator/latest/install/)
- [Gateway API Docs](https://gateway-api.sigs.k8s.io/)
