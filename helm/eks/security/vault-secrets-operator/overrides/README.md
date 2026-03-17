# Vault Secrets Operator (VSO) on EKS

Sync secrets from Vault to native Kubernetes Secrets. Unlike Vault Agent Injector, VSO creates actual K8s Secrets that work with Reloader for auto-restart!

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         COMPLETE SETUP                                  │
│                                                                         │
│  ┌─────────────────────┐      ┌─────────────────────┐                  │
│  │   VAULT SERVER      │      │   VSO (Operator)    │                  │
│  │   (vault chart)     │◄────►│   (this chart)      │                  │
│  │                     │      │                     │                  │
│  │  • Store secrets    │      │  • Sync to K8s      │                  │
│  │  • UI/API           │      │  • Watch changes    │                  │
│  │  • KMS auto-unseal  │      │  • Create Secrets   │                  │
│  │  • HA mode          │      │                     │                  │
│  └─────────────────────┘      └─────────────────────┘                  │
│           │                            │                               │
│           │                            ▼                               │
│           │                   ┌─────────────────────┐                  │
│           │                   │   K8s Secret        │                  │
│           │                   │   (native)          │                  │
│           │                   └─────────────────────┘                  │
│           │                            │                               │
│           │                            ▼                               │
│           │                   ┌─────────────────────┐                  │
│           │                   │   Reloader          │                  │
│           │                   │   (auto-restart)    │                  │
│           │                   └─────────────────────┘                  │
│           │                            │                               │
│           ▼                            ▼                               │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │                         APPLICATION POD                          │  │
│  │                                                                   │  │
│  │   envFrom:                                                        │  │
│  │     - secretRef:                                                  │  │
│  │         name: myapp-secrets                                       │  │
│  └─────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

**VSO requires a running Vault Server!** This chart only installs the operator (client).

---

## Comparison: Vault Agent Injector vs VSO vs ESO

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    VAULT AGENT INJECTOR                                 │
│                                                                         │
│  Vault → Agent Sidecar → File /vault/secrets/.env → App reads file     │
│                                                                         │
│  ❌ No K8s Secret created                                               │
│  ❌ Reloader cannot detect changes                                      │
│  ❌ Must restart pod manually                                           │
│  ✅ Dynamic secrets (PKI, AWS STS)                                      │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                    VAULT SECRETS OPERATOR (VSO)                         │
│                                                                         │
│  Vault → VSO → K8s Secret → Pod envFrom/volumeMount                    │
│                    │                                                    │
│             Reloader detects ──→ Auto restart pod                      │
│                                                                         │
│  ✅ Creates native K8s Secret                                           │
│  ✅ Reloader works (auto-restart on secret change)                     │
│  ✅ Uses existing Vault infrastructure                                  │
│  ✅ Vault policies and auth                                             │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                    EXTERNAL SECRETS OPERATOR (ESO)                      │
│                                                                         │
│  AWS SM/GCP SM → ESO → K8s Secret → Pod envFrom/volumeMount            │
│                                                                         │
│  ✅ Creates native K8s Secret                                           │
│  ✅ Reloader works                                                      │
│  ✅ Multi-provider (AWS, GCP, Azure, Vault)                            │
│  ❌ No Vault-specific features (dynamic secrets)                        │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

- EKS cluster with kubectl access
- Helm 3.x installed

---

## Step 1: Install Vault Server (REQUIRED)

VSO needs a Vault Server to connect to. Use the `vault-injector` chart (can disable injector if only using VSO).

### 1.1 AWS Setup for KMS Auto-Unseal

```bash
# Create KMS key for auto-unseal
aws kms create-key --description "Vault Auto-Unseal Key" --region ap-southeast-1

# Note the KeyId, e.g.: arn:aws:kms:ap-southeast-1:123456789:key/abc-123-def

# Create IAM policy
cat > vault-kms-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:DescribeKey"
      ],
      "Resource": "arn:aws:kms:ap-southeast-1:YOUR_ACCOUNT_ID:key/YOUR_KMS_KEY_ID"
    }
  ]
}
EOF

aws iam create-policy \
  --policy-name VaultKMSUnsealPolicy \
  --policy-document file://vault-kms-policy.json
```

### 1.2 Create IAM Role for IRSA

```bash
# Get OIDC provider
OIDC_PROVIDER=$(aws eks describe-cluster --name YOUR_CLUSTER_NAME \
  --query "cluster.identity.oidc.issuer" --output text | sed -e "s/^https:\/\///")

# Create trust policy
cat > vault-trust-policy.json << EOF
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
          "${OIDC_PROVIDER}:sub": "system:serviceaccount:vault:vault-server",
          "${OIDC_PROVIDER}:aud": "sts.amazonaws.com"
        }
      }
    }
  ]
}
EOF

# Create role and attach policy
aws iam create-role \
  --role-name VaultServerRole \
  --assume-role-policy-document file://vault-trust-policy.json

aws iam attach-role-policy \
  --role-name VaultServerRole \
  --policy-arn arn:aws:iam::YOUR_ACCOUNT_ID:policy/VaultKMSUnsealPolicy
```

### 1.3 Install Vault Server

```bash
# Add Helm repo
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update

# Create namespace
kubectl create namespace vault

# Install Vault Server (from vault-injector chart or official)
# Option A: Use vault-injector chart with injector disabled
helm upgrade --install vault ../vault-injector \
  -n vault \
  -f ../vault-injector/overrides/values.yaml \
  --set injector.enabled=false  # Disable injector if only using VSO

# Option B: Use official chart directly
helm upgrade --install vault hashicorp/vault \
  -n vault \
  --set "server.ha.enabled=true" \
  --set "server.ha.replicas=3" \
  --set 'server.ha.config=
ui = true
listener "tcp" {
  tls_disable = 1
  address = "[::]:8200"
  cluster_address = "[::]:8201"
}
seal "awskms" {
  region     = "ap-southeast-1"
  kms_key_id = "YOUR_KMS_KEY_ARN"
}
service_registration "kubernetes" {}
storage "raft" {
  path = "/vault/data"
}
' \
  --set "server.serviceAccount.annotations.eks\.amazonaws\.com/role-arn=arn:aws:iam::YOUR_ACCOUNT_ID:role/VaultServerRole"
```

### 1.4 Initialize Vault (First time only)

```bash
# Check pods
kubectl get pods -n vault
# NAME                                   READY   STATUS    RESTARTS   AGE
# vault-0                                0/1     Running   0          30s
# vault-1                                0/1     Running   0          30s
# vault-2                                0/1     Running   0          30s

# Initialize Vault (only on vault-0)
kubectl exec -it vault-0 -n vault -- vault operator init

# Output:
# Recovery Key 1: xxxxx
# Recovery Key 2: xxxxx
# ...
# Initial Root Token: hvs.xxxxx
#
# IMPORTANT: Save these recovery keys and root token securely!

# With KMS auto-unseal, Vault should auto-unseal after init
# Check status
kubectl exec -it vault-0 -n vault -- vault status
# Sealed: false  ← Should be false (unsealed)
```

### 1.5 Join Raft Cluster (HA mode)

```bash
# Join vault-1 and vault-2 to cluster
kubectl exec -it vault-1 -n vault -- vault operator raft join http://vault-0.vault-internal:8200
kubectl exec -it vault-2 -n vault -- vault operator raft join http://vault-0.vault-internal:8200

# Verify cluster
kubectl exec -it vault-0 -n vault -- vault operator raft list-peers
```

### 1.6 Verify Vault UI Access

```bash
# Port forward to access UI
kubectl port-forward svc/vault-ui -n vault 8200:8200

# Open http://localhost:8200
# Login with root token from init step
```

---

## Step 2: Install Vault Secrets Operator

```bash
# Add Helm repo
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update

# Create namespace
kubectl create namespace vault-secrets-operator

# Install VSO
helm upgrade --install vault-secrets-operator hashicorp/vault-secrets-operator \
  -n vault-secrets-operator \
  -f overrides/values.yaml

# Verify
kubectl get pods -n vault-secrets-operator
```

---

## Step 2: Configure Vault

### 2.1 Enable Kubernetes Auth in Vault

```bash
# Exec into Vault pod
kubectl exec -it vault-0 -n vault -- sh

# Enable Kubernetes auth
vault auth enable kubernetes

# Configure Kubernetes auth
vault write auth/kubernetes/config \
  kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443"

# Create policy for VSO
vault policy write vso-policy - <<EOF
path "secret/data/*" {
  capabilities = ["read", "list"]
}
EOF

# Create role for VSO
vault write auth/kubernetes/role/vault-secrets-operator \
  bound_service_account_names=vault-secrets-operator \
  bound_service_account_namespaces=vault-secrets-operator \
  policies=vso-policy \
  ttl=1h
```

### 2.2 Create Secret in Vault

```bash
vault kv put secret/myapp/config \
  DB_HOST="postgres.example.com" \
  DB_USER="myapp" \
  DB_PASSWORD="supersecret123" \
  API_KEY="sk-xxxxxxxxxxxx"
```

---

## Step 3: Create VaultConnection (Optional - if not using default)

```yaml
# vault-connection.yaml
apiVersion: secrets.hashicorp.com/v1beta1
kind: VaultConnection
metadata:
  name: vault-connection
  namespace: myapp
spec:
  address: http://vault.vault:8200
  skipTLSVerify: false
```

---

## Step 4: Create VaultAuth

```yaml
# vault-auth.yaml
apiVersion: secrets.hashicorp.com/v1beta1
kind: VaultAuth
metadata:
  name: vault-auth
  namespace: myapp
spec:
  vaultConnectionRef: vault-connection  # or omit to use default
  method: kubernetes
  mount: kubernetes
  kubernetes:
    role: myapp-role
    serviceAccount: myapp-sa
```

---

## Step 5: Create VaultStaticSecret

This is where VSO creates K8s Secret from Vault:

```yaml
# vault-static-secret.yaml
apiVersion: secrets.hashicorp.com/v1beta1
kind: VaultStaticSecret
metadata:
  name: myapp-secrets
  namespace: myapp
spec:
  vaultAuthRef: vault-auth
  mount: secret
  type: kv-v2
  path: myapp/config

  # K8s Secret to create
  destination:
    name: myapp-secrets  # K8s Secret name
    create: true
    overwrite: true
    type: Opaque

  # Refresh interval
  refreshAfter: 30s

  # Optional: transform keys
  # transformation:
  #   templates:
  #     DB_HOST:
  #       text: "{{ .Secrets.db_host }}"
```

```bash
kubectl apply -f vault-static-secret.yaml

# Verify K8s Secret created
kubectl get secret myapp-secrets -n myapp
kubectl get secret myapp-secrets -n myapp -o jsonpath='{.data}' | jq
```

---

## Step 6: Use in Pod with Reloader

```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: myapp
  annotations:
    # Reloader: auto-restart when secret changes!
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
      serviceAccountName: myapp-sa
      containers:
        - name: myapp
          image: myapp:latest
          # Load all keys as env vars
          envFrom:
            - secretRef:
                name: myapp-secrets
```

---

## Complete Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    SECRET UPDATE FLOW WITH VSO                          │
│                                                                         │
│  1. Update secret in Vault                                              │
│         │                                                               │
│         ▼                                                               │
│  2. VSO polls every refreshAfter (e.g., 30s)                           │
│         │                                                               │
│         ▼                                                               │
│  3. VSO updates K8s Secret                                              │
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

## Dynamic Secrets (VaultDynamicSecret)

VSO also supports Vault dynamic secrets (AWS, databases, PKI):

```yaml
# vault-dynamic-secret.yaml
apiVersion: secrets.hashicorp.com/v1beta1
kind: VaultDynamicSecret
metadata:
  name: aws-creds
  namespace: myapp
spec:
  vaultAuthRef: vault-auth
  mount: aws
  path: creds/my-role

  destination:
    name: aws-creds
    create: true

  # Renew before expiry
  renewalPercent: 67
```

---

## Comparison Summary

| Feature | Vault Injector | VSO | ESO |
|---------|---------------|-----|-----|
| Secret storage | File in pod | K8s Secret | K8s Secret |
| Reloader support | ❌ | ✅ | ✅ |
| Dynamic secrets | ✅ | ✅ | ❌ |
| Backend | Vault only | Vault only | Multi-provider |
| Deployment | Sidecar per pod | Single operator | Single operator |

**Use VSO when:**
- Need Vault-specific features (dynamic secrets, PKI)
- Want auto-rotation with Reloader
- Already have Vault infrastructure

**Use Vault Injector when:**
- Need file-based secrets (`/vault/secrets/.env`)
- Don't need auto-restart
- Simple setup without extra CRDs

**Use ESO when:**
- Using AWS Secrets Manager/GCP SM primarily
- Multi-cloud setup
- Don't need Vault dynamic secrets

---

## Troubleshooting

```bash
# Check VSO logs
kubectl logs -n vault-secrets-operator -l app.kubernetes.io/name=vault-secrets-operator

# Check VaultStaticSecret status
kubectl get vaultstaticsecret -n myapp
kubectl describe vaultstaticsecret myapp-secrets -n myapp

# Check if K8s Secret was created
kubectl get secret myapp-secrets -n myapp

# Check Vault connection
kubectl get vaultconnection -A
kubectl get vaultauth -A
```
