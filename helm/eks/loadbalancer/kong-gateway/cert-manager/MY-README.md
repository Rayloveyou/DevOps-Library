# cert-manager - EKS

Automatic SSL/TLS certificate management for Kubernetes using Let's Encrypt.

## Source

- **Chart**: cert-manager
- **Version**: v1.18.2
- **App Version**: v1.18.2
- **Repository**: https://charts.jetstack.io

## How It Works

```
1. Create ClusterIssuer (Let's Encrypt config)
2. Create Ingress with cert-manager annotation
3. cert-manager automatically:
   - Creates Certificate resource
   - Performs ACME challenge (HTTP01 or DNS01)
   - Stores certificate in K8s Secret
   - Auto-renews before expiry
```

## Installation

```bash
# Create namespace
kubectl create namespace cert-manager

# Install cert-manager
helm install cert-manager . \
    -n cert-manager \
    -f overrides/values.yaml
```

## Post-Installation

### 1. Verify Installation
```bash
kubectl get pods -n cert-manager
kubectl get crd | grep cert-manager
```

### 2. Create ClusterIssuer

**Option A: HTTP01 Challenge (Simple)**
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

**Option B: DNS01 Challenge (for Wildcard certs)**
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod-dns
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-prod-dns
    solvers:
      - dns01:
          route53:
            region: ap-northeast-2
            # Use IRSA for authentication
```

### 3. Apply ClusterIssuer
```bash
kubectl apply -f cluster-issuer.yaml
```

## Usage with Ingress

### Automatic Certificate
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

### Manual Certificate
```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: app-cert
  namespace: default
spec:
  secretName: app-tls
  issuerRef:
    name: letsencrypt-prod
    kind: ClusterIssuer
  dnsNames:
    - app.example.com
    - www.example.com
```

## DNS01 with Route53 (IRSA)

### 1. Create IAM Policy
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "route53:GetChange",
      "Resource": "arn:aws:route53:::change/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "route53:ChangeResourceRecordSets",
        "route53:ListResourceRecordSets"
      ],
      "Resource": "arn:aws:route53:::hostedzone/*"
    },
    {
      "Effect": "Allow",
      "Action": "route53:ListHostedZonesByName",
      "Resource": "*"
    }
  ]
}
```

### 2. Create IRSA Role
```bash
eksctl create iamserviceaccount \
    --cluster=my-cluster \
    --namespace=cert-manager \
    --name=cert-manager \
    --attach-policy-arn=arn:aws:iam::123456789012:policy/CertManagerRoute53Policy \
    --approve \
    --override-existing-serviceaccounts
```

### 3. Update overrides/values.yaml
```yaml
serviceAccount:
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::123456789012:role/cert-manager-route53
```

## Troubleshooting

### Check Certificate Status
```bash
kubectl get certificate -A
kubectl describe certificate <name>
```

### Check CertificateRequest
```bash
kubectl get certificaterequest -A
kubectl describe certificaterequest <name>
```

### Check Orders and Challenges
```bash
kubectl get order -A
kubectl get challenge -A
```

### Check cert-manager Logs
```bash
kubectl logs -n cert-manager -l app=cert-manager
```

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Challenge pending | Ingress not accessible | Check ingress controller |
| Rate limit | Too many requests | Wait or use staging issuer |
| DNS propagation | DNS01 slow | Wait for propagation |

## Staging Issuer (Testing)

Use staging for testing (no rate limits):
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-staging
spec:
  acme:
    server: https://acme-staging-v02.api.letsencrypt.org/directory
    email: admin@example.com
    privateKeySecretRef:
      name: letsencrypt-staging
    solvers:
      - http01:
          ingress:
            class: nginx
```

## Upgrade

```bash
helm upgrade cert-manager . \
    -n cert-manager \
    -f overrides/values.yaml
```
