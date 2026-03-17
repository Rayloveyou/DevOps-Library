# External Secrets Operator (ESO) on EKS

Sync secrets from external secret stores (AWS Secrets Manager, Vault, etc.) to Kubernetes Secrets.

## Architecture Comparison

### Vault Agent Injector vs External Secrets Operator

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    VAULT AGENT INJECTOR                                 │
│                                                                         │
│  Vault → Agent Sidecar → File /vault/secrets/.env → App reads file     │
│                                                                         │
│  ❌ No K8s Secret created                                               │
│  ❌ Reloader cannot detect changes                                      │
│  ❌ Must restart pod manually after secret update                       │
│  ✅ No extra operator needed (injector comes with Vault)               │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                    EXTERNAL SECRETS OPERATOR                            │
│                                                                         │
│  AWS SM/Vault → ESO → K8s Secret → Pod envFrom/volumeMount             │
│                           │                                             │
│                    Reloader detects ──→ Auto restart pod               │
│                                                                         │
│  ✅ Creates native K8s Secret                                           │
│  ✅ Reloader works (auto-restart on secret change)                     │
│  ✅ Standard K8s secret consumption (envFrom, volumeMount)             │
│  ❌ Requires ESO operator deployment                                    │
└─────────────────────────────────────────────────────────────────────────┘
```

**Recommendation:** Use ESO for production workloads that need auto-rotation.

---

## Prerequisites

- EKS cluster running
- AWS Secrets Manager with secrets created
- IAM role for IRSA

---

## Step 1: AWS Setup

### 1.1 Create IAM Policy for ESO

```bash
cat > eso-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret",
        "secretsmanager:ListSecrets"
      ],
      "Resource": "arn:aws:secretsmanager:ap-southeast-1:YOUR_ACCOUNT_ID:secret:*"
    }
  ]
}
EOF

aws iam create-policy \
  --policy-name ExternalSecretsOperatorPolicy \
  --policy-document file://eso-policy.json
```

### 1.2 Create IAM Role for IRSA

```bash
# Get OIDC provider
OIDC_PROVIDER=$(aws eks describe-cluster --name YOUR_CLUSTER_NAME --query "cluster.identity.oidc.issuer" --output text | sed -e "s/^https:\/\///")

# Create trust policy
cat > eso-trust-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::YOUR_ACCOUNT_ID:oidc-provider/${OIDC_PROVIDER}"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "${OIDC_PROVIDER}:sub": "system:serviceaccount:external-secrets:external-secrets",
          "${OIDC_PROVIDER}:aud": "sts.amazonaws.com"
        }
      }
    }
  ]
}
EOF

# Create role
aws iam create-role \
  --role-name ExternalSecretsOperatorRole \
  --assume-role-policy-document file://eso-trust-policy.json

# Attach policy
aws iam attach-role-policy \
  --role-name ExternalSecretsOperatorRole \
  --policy-arn arn:aws:iam::YOUR_ACCOUNT_ID:policy/ExternalSecretsOperatorPolicy
```

### 1.3 Create Secret in AWS Secrets Manager

```bash
# Create secret with JSON structure
aws secretsmanager create-secret \
  --name prod/myapp/config \
  --secret-string '{"DB_HOST":"postgres.example.com","DB_USER":"myapp","DB_PASSWORD":"supersecret123","API_KEY":"sk-xxxx"}'
```

---

## Step 2: Install External Secrets Operator

```bash
# Add Helm repo
helm repo add external-secrets https://charts.external-secrets.io
helm repo update

# Install ESO
helm upgrade --install external-secrets external-secrets-operator \
  -n external-secrets \
  -f external-secrets-operator/overrides/values.yaml \
  --create-namespace

# Verify
kubectl get pods -n external-secrets
```

---

## Step 3: Create ClusterSecretStore

ClusterSecretStore defines how ESO connects to AWS Secrets Manager:

```yaml
# cluster-secret-store.yaml
apiVersion: external-secrets.io/v1
kind: ClusterSecretStore
metadata:
  name: aws-secrets-manager
spec:
  provider:
    aws:
      service: SecretsManager
      region: ap-southeast-1
      auth:
        jwt:
          serviceAccountRef:
            name: external-secrets
            namespace: external-secrets
```

```bash
kubectl apply -f cluster-secret-store.yaml

# Verify
kubectl get clustersecretstore
# NAME                   AGE    STATUS   CAPABILITIES   READY
# aws-secrets-manager    30s    Valid    ReadWrite      True
```

---

## Step 4: Create ExternalSecret

ExternalSecret syncs specific secret from AWS to K8s:

```yaml
# external-secret.yaml
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: myapp-secrets
  namespace: myapp
spec:
  refreshInterval: 5s # Check for updates every 5 seconds
  secretStoreRef:
    name: aws-secrets-manager
    kind: ClusterSecretStore
  target:
    name: myapp-secrets # K8s Secret name to create
    creationPolicy: Owner
  dataFrom:
    - extract:
        key: prod/myapp/config # AWS Secrets Manager secret name
```

```bash
kubectl apply -f external-secret.yaml

# Verify ExternalSecret status
kubectl get externalsecret -n myapp
# NAME            STORE                 REFRESH INTERVAL   STATUS
# myapp-secrets   aws-secrets-manager   5m                 SecretSynced

# Verify K8s Secret created
kubectl get secret myapp-secrets -n myapp
kubectl get secret myapp-secrets -n myapp -o jsonpath='{.data}' | jq
```

---

## Step 5: Use in Pod with Reloader

### 5.1 Deploy Application

```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: myapp
  annotations:
    # Reloader: auto-restart when secret changes
    reloader.stakater.com/auto: "true"
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
    spec:
      containers:
        - name: myapp
          image: myapp:latest
          # Option 1: Load all keys as env vars
          envFrom:
            - secretRef:
                name: myapp-secrets
          # Option 2: Mount as file
          # volumeMounts:
          #   - name: secrets
          #     mountPath: /etc/secrets
          #     readOnly: true
      # volumes:
      #   - name: secrets
      #     secret:
      #       secretName: myapp-secrets
```

### 5.2 Install Reloader (if not installed)

```bash
helm repo add stakater https://stakater.github.io/stakater-charts
helm repo update

helm upgrade --install reloader stakater/reloader \
  -n kube-system \
  --set reloader.watchGlobally=true
```

---

## Complete Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    SECRET UPDATE FLOW WITH ESO                          │
│                                                                         │
│  1. Update secret in AWS Secrets Manager                                │
│         │                                                               │
│         ▼                                                               │
│  2. ESO polls every refreshInterval (e.g., 5m)                          │
│         │                                                               │
│         ▼                                                               │
│  3. ESO updates K8s Secret                                              │
│         │                                                               │
│         ▼                                                               │
│  4. Reloader detects K8s Secret change                                  │
│         │                                                               │
│         ▼                                                               │
│  5. Reloader triggers rolling restart of Deployment                     │
│         │                                                               │
│         ▼                                                               │
│  6. New pods start with updated secrets ✅                              │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Helm Template for ExternalSecret

Reusable template like GKE (notex-devops):

```yaml
# templates/external-secrets.yaml
{{- range $externalSecret := .Values.externalSecrets }}
---
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: {{ $externalSecret.name }}
  namespace: {{ $.Release.Namespace | quote }}
spec:
  refreshInterval: {{ $externalSecret.refreshInterval }}
  secretStoreRef:
    name: {{ $externalSecret.clusterSecretStoreName }}
    kind: ClusterSecretStore
  target:
    name: {{ $externalSecret.secretName }}
    creationPolicy: Owner
  dataFrom:
    - extract:
        key: {{ $externalSecret.secretManagerName }}
{{- end }}
```

```yaml
# values.yaml
externalSecrets:
  - name: myapp-secrets
    secretName: myapp-secrets
    clusterSecretStoreName: aws-secrets-manager
    secretManagerName: prod/myapp/config
    refreshInterval: 5m
```

---

## ClusterSecretStore for Vault (Alternative)

If using Vault instead of AWS Secrets Manager:

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ClusterSecretStore
metadata:
  name: vault-backend
spec:
  provider:
    vault:
      server: "http://vault.vault:8200"
      path: "secret"
      version: "v2"
      auth:
        kubernetes:
          mountPath: "kubernetes"
          role: "external-secrets"
          serviceAccountRef:
            name: external-secrets
            namespace: external-secrets
```

---

## Comparison Summary

| Feature        | Vault Agent Injector | External Secrets Operator       |
| -------------- | -------------------- | ------------------------------- |
| Secret storage | File in pod          | K8s Secret                      |
| Auto-reload    | ❌ Manual restart    | ✅ With Reloader                |
| Integration    | Vault only           | AWS SM, Vault, GCP SM, Azure KV |
| Deployment     | Sidecar per pod      | Single operator                 |
| K8s native     | ❌ File-based        | ✅ envFrom, volumeMount         |

**Use ESO when:**

- Need auto-rotation with Reloader
- Using AWS Secrets Manager
- Want standard K8s secret consumption

**Use Vault Injector when:**

- Already have Vault infrastructure
- Need Vault-specific features (dynamic secrets, PKI)
- Don't need auto-rotation
