# Nginx Ingress - EKS

NGINX Ingress Controller with cert-manager for automatic SSL on Amazon EKS.

## Structure

```
nginx/
├── ingress-nginx/            # NGINX Ingress Controller
│   ├── Chart.yaml
│   ├── templates/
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
| ingress-nginx | 4.13.1 | 1.13.1 |
| cert-manager | v1.18.2 | v1.18.2 |

## Architecture

```
Internet → NLB → Ingress-Nginx → Services
                      ↑
         cert-manager + Let's Encrypt
```

- SSL terminates at Ingress Controller
- cert-manager auto-issues/renews certificates
- Simple, cost-effective setup

## Prerequisites

1. **AWS Load Balancer Controller** installed (see `../alb/`)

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
            class: nginx
```

```bash
kubectl apply -f cluster-issuer.yaml
```

### Step 3: Install ingress-nginx
```bash
kubectl create namespace ingress-nginx

helm install ingress-nginx ./ingress-nginx \
    -n ingress-nginx \
    -f ingress-nginx/overrides/values.yaml
```

### Step 4: Get NLB DNS
```bash
kubectl get svc -n ingress-nginx ingress-nginx-controller \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

Point your domain to this NLB DNS (CNAME or Route53 Alias).

## Usage

### Create Ingress with auto SSL
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-app
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
spec:
  ingressClassName: nginx
  tls:
    - hosts:
        - app.example.com
      secretName: app-tls  # cert-manager creates this
  rules:
    - host: app.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-app
                port:
                  number: 80
```

## Troubleshooting

```bash
# Check ingress-nginx
kubectl get pods -n ingress-nginx
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx

# Check cert-manager
kubectl get pods -n cert-manager
kubectl get certificate -A
kubectl describe certificate <name>

# Check certificate challenges
kubectl get challenge -A
```
