# Vault on EKS - Complete Setup Guide

HashiCorp Vault for secrets management with AWS KMS auto-unseal and Agent Injector.

## Table of Contents
- [Architecture Overview](#architecture-overview)
- [Prerequisites](#prerequisites)
- [Step 1: AWS Setup](#step-1-aws-setup)
- [Step 2: Deploy Vault](#step-2-deploy-vault)
- [Step 3: Initialize Vault](#step-3-initialize-vault)
- [Step 4: Configure Kubernetes Auth](#step-4-configure-kubernetes-auth)
- [Step 5: Create Policies and Secrets](#step-5-create-policies-and-secrets)
- [Step 6: Use Secrets in Pods](#step-6-use-secrets-in-pods)
- [Troubleshooting](#troubleshooting)

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              EKS CLUSTER                                │
│                                                                         │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │                     VAULT NAMESPACE                               │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐               │  │
│  │  │  Vault-0    │  │  Vault-1    │  │  Vault-2    │   (HA Mode)   │  │
│  │  │  (Active)   │  │  (Standby)  │  │  (Standby)  │               │  │
│  │  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘               │  │
│  │         │                │                │                       │  │
│  │  ┌──────▼────────────────▼────────────────▼──────┐               │  │
│  │  │              Vault Agent Injector              │               │  │
│  │  │         (Mutating Admission Webhook)           │               │  │
│  │  └───────────────────────┬────────────────────────┘               │  │
│  └──────────────────────────│────────────────────────────────────────┘  │
│                             │                                           │
│  ┌──────────────────────────│────────────────────────────────────────┐  │
│  │                    APP NAMESPACE                                  │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │                         POD                                  │ │  │
│  │  │  ┌─────────────────┐    ┌─────────────────────────────────┐ │ │  │
│  │  │  │   Application   │    │   Vault Agent Sidecar           │ │ │  │
│  │  │  │                 │◄───│   - Authenticates with K8s SA   │ │ │  │
│  │  │  │   Reads from    │    │   - Fetches secrets             │ │ │  │
│  │  │  │   /vault/secrets│    │   - Renders to shared volume    │ │ │  │
│  │  │  └─────────────────┘    └─────────────────────────────────┘ │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  └──────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                    │                              │
              ┌─────▼─────┐                  ┌─────▼─────┐
              │  AWS KMS  │                  │  AWS RDS  │
              │ (Unseal)  │                  │(PostgreSQL)│
              └───────────┘                  └───────────┘
```

### Key Components

| Component | Purpose |
|-----------|---------|
| **Vault Server** | Core secrets engine - stores and manages secrets |
| **AWS KMS** | Auto-unseal - Vault auto-unseals on restart |
| **PostgreSQL (RDS)** | HA storage backend for Vault data |
| **Vault Injector** | Webhook that injects sidecar into pods |
| **Vault Agent** | Sidecar that fetches secrets for app |

---

## Prerequisites

- EKS cluster running
- `kubectl` configured
- `helm` v3+
- AWS CLI configured
- `vault` CLI installed (optional, for manual operations)

---

## Step 1: AWS Setup

### 1.1 Create KMS Key for Auto-Unseal

```bash
# Create KMS key
aws kms create-key \
  --description "Vault Auto-Unseal Key" \
  --tags TagKey=Purpose,TagValue=vault-unseal \
  --region ap-southeast-1

# Save the KeyId from output, e.g., "arn:aws:kms:ap-southeast-1:123456789:key/abc-123-xyz"

# Create alias (optional)
aws kms create-alias \
  --alias-name alias/vault-unseal \
  --target-key-id <KEY_ID> \
  --region ap-southeast-1
```

### 1.2 Create IAM Policy for Vault

```bash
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

### 1.3 Create IAM Role for IRSA

```bash
# Get OIDC provider
OIDC_PROVIDER=$(aws eks describe-cluster --name YOUR_CLUSTER_NAME --query "cluster.identity.oidc.issuer" --output text | sed -e "s/^https:\/\///")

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

# Create role
aws iam create-role \
  --role-name VaultServerRole \
  --assume-role-policy-document file://vault-trust-policy.json

# Attach KMS policy
aws iam attach-role-policy \
  --role-name VaultServerRole \
  --policy-arn arn:aws:iam::YOUR_ACCOUNT_ID:policy/VaultKMSUnsealPolicy
```

### 1.4 Create PostgreSQL Database (RDS)

```bash
# Create RDS PostgreSQL instance
aws rds create-db-instance \
  --db-instance-identifier vault-db \
  --db-instance-class db.t3.micro \
  --engine postgres \
  --engine-version 15 \
  --master-username vaultadmin \
  --master-user-password YOUR_STRONG_PASSWORD \
  --allocated-storage 20 \
  --vpc-security-group-ids sg-xxx \
  --db-subnet-group-name your-subnet-group \
  --no-publicly-accessible

# Connect and create database
psql -h vault-db.xxx.rds.amazonaws.com -U vaultadmin -d postgres
CREATE DATABASE vault;
\q
```

---

## Step 2: Deploy Vault

### 2.1 Update values.yaml

Edit `overrides/values.yaml`:

```yaml
server:
  ha:
    enabled: true
    replicas: 3
    config: |
      ui = true

      listener "tcp" {
        tls_disable = 1
        address = "[::]:8200"
        cluster_address = "[::]:8201"
      }

      seal "awskms" {
        region     = "ap-southeast-1"
        kms_key_id = "arn:aws:kms:ap-southeast-1:123456789:key/abc-123-xyz"
      }

      service_registration "kubernetes" {}

      storage "postgresql" {
        connection_url = "postgres://vaultadmin:YOUR_PASSWORD@vault-db.xxx.rds.amazonaws.com:5432/vault"
        table = "vault_kv_store"
        ha_enabled = "true"
        ha_table = "vault_ha_locks"
      }

  serviceAccount:
    create: true
    name: "vault-server"
    annotations:
      eks.amazonaws.com/role-arn: "arn:aws:iam::123456789:role/VaultServerRole"
```

### 2.2 Install with Helm

```bash
# Create namespace
kubectl create namespace vault

# Install Vault
helm upgrade --install vault . \
  -n vault \
  -f overrides/values.yaml

# Check pods
kubectl get pods -n vault
# Expected: vault-0, vault-1, vault-2 (Running), vault-agent-injector-xxx (Running)
```

---

## Step 3: Initialize Vault

### 3.1 Initialize (First Time Only)

```bash
# Exec into vault-0
kubectl exec -it vault-0 -n vault -- sh

# Initialize Vault (with KMS auto-unseal, only need 1 recovery key)
vault operator init -recovery-shares=1 -recovery-threshold=1

# Output:
# Recovery Key 1: xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# Initial Root Token: hvs.xxxxxxxxxxxxxxxxxxxxxxxx
#
# SAVE THESE SECURELY! Recovery key is for emergency recovery only.

# Exit
exit
```

### 3.2 Check Status

```bash
# All pods should auto-unseal now
kubectl exec -it vault-0 -n vault -- vault status

# Expected output:
# Seal Type       awskms
# Initialized     true
# Sealed          false  <-- Important!
# HA Enabled      true
# HA Cluster      https://vault-0.vault-internal:8201
# HA Mode         active
```

### 3.3 Join Other Pods to Cluster (if using Raft)

```bash
# Skip this if using PostgreSQL storage
# Only needed for Raft storage:
kubectl exec -it vault-1 -n vault -- vault operator raft join http://vault-0.vault-internal:8200
kubectl exec -it vault-2 -n vault -- vault operator raft join http://vault-0.vault-internal:8200
```

---

## Step 4: Configure Kubernetes Auth

### 4.1 Enable Kubernetes Auth Method

```bash
# Login with root token
kubectl exec -it vault-0 -n vault -- sh
vault login <ROOT_TOKEN>

# Enable kubernetes auth
vault auth enable kubernetes

# Configure with in-cluster settings
vault write auth/kubernetes/config \
  kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443"

exit
```

### 4.2 Understanding the Auth Flow

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    KUBERNETES AUTH FLOW                                 │
│                                                                         │
│  1. Pod created with ServiceAccount                                     │
│         │                                                               │
│         ▼                                                               │
│  2. Vault Agent reads SA JWT token from                                 │
│     /var/run/secrets/kubernetes.io/serviceaccount/token                 │
│         │                                                               │
│         ▼                                                               │
│  3. Agent sends JWT to Vault: POST /v1/auth/kubernetes/login            │
│         │                                                               │
│         ▼                                                               │
│  4. Vault validates JWT with K8s API (TokenReview)                      │
│         │                                                               │
│         ▼                                                               │
│  5. If valid → Vault returns Vault token with attached policies         │
│         │                                                               │
│         ▼                                                               │
│  6. Agent uses Vault token to read secrets                              │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Step 5: Create Policies and Secrets

### 5.1 Create a Secret Engine

```bash
kubectl exec -it vault-0 -n vault -- sh
vault login <ROOT_TOKEN>

# Enable KV v2 secrets engine
vault secrets enable -path=secret kv-v2

# Create a secret
vault kv put secret/myapp/config \
  db_host="postgres.example.com" \
  db_user="myapp" \
  db_password="supersecret123" \
  api_key="sk-xxxxxxxxxxxx"

# Verify
vault kv get secret/myapp/config
```

### 5.2 Create Policy

```bash
# Create policy file
cat <<EOF | vault policy write myapp-policy -
# Allow read access to myapp secrets
path "secret/data/myapp/*" {
  capabilities = ["read"]
}

# Allow listing secrets (optional)
path "secret/metadata/myapp/*" {
  capabilities = ["list"]
}
EOF

# Verify policy
vault policy read myapp-policy
```

### 5.3 Create Kubernetes Auth Role

```bash
# Create role that binds:
# - ServiceAccount: myapp-sa
# - Namespace: myapp
# - Policy: myapp-policy

vault write auth/kubernetes/role/myapp \
  bound_service_account_names=myapp-sa \
  bound_service_account_namespaces=myapp \
  policies=myapp-policy \
  ttl=1h

exit
```

### 5.4 Summary of Relationships

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    VAULT RBAC STRUCTURE                                 │
│                                                                         │
│  ┌─────────────────┐      ┌─────────────────┐      ┌─────────────────┐ │
│  │  K8s Namespace  │      │    Vault Role   │      │  Vault Policy   │ │
│  │    + Service    │─────▶│                 │─────▶│                 │ │
│  │    Account      │      │ auth/k8s/role/  │      │ policies/       │ │
│  │                 │      │ myapp           │      │ myapp-policy    │ │
│  └─────────────────┘      └─────────────────┘      └────────┬────────┘ │
│                                                              │          │
│                                                              ▼          │
│                                                    ┌─────────────────┐ │
│                                                    │  Secret Path    │ │
│                                                    │                 │ │
│                                                    │ secret/data/    │ │
│                                                    │ myapp/*         │ │
│                                                    └─────────────────┘ │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Step 6: Use Secrets in Pods

### 6.1 Create Application Namespace and ServiceAccount

```bash
kubectl create namespace myapp

kubectl create serviceaccount myapp-sa -n myapp
```

### 6.2 Deploy Pod with Vault Agent Injector (Basic)

```yaml
# myapp-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: myapp
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
      annotations:
        # Enable Vault Agent Injector
        vault.hashicorp.com/agent-inject: "true"

        # Vault role to use for authentication
        vault.hashicorp.com/role: "myapp"

        # Secret to inject (default path: /vault/secrets/config.txt)
        vault.hashicorp.com/agent-inject-secret-config.txt: "secret/data/myapp/config"

        # Template for rendering (optional - formats the output)
        vault.hashicorp.com/agent-inject-template-config.txt: |
          {{- with secret "secret/data/myapp/config" -}}
          DB_HOST={{ .Data.data.db_host }}
          DB_USER={{ .Data.data.db_user }}
          DB_PASSWORD={{ .Data.data.db_password }}
          API_KEY={{ .Data.data.api_key }}
          {{- end }}
    spec:
      serviceAccountName: myapp-sa
      containers:
        - name: myapp
          image: nginx:alpine
          command: ["sh", "-c", "cat /vault/secrets/config.txt && sleep 3600"]
```

### 6.3 Production Pattern - Dynamic .env File

Đây là cách Onel project sử dụng - render tất cả secrets thành file `.env` với dynamic key iteration:

```yaml
# production-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: myapp
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
      annotations:
        # Enable Vault Agent Injector
        vault.hashicorp.com/agent-inject: 'true'

        # Vault role (format: <app-name>-role)
        vault.hashicorp.com/role: 'myapp-role'

        # Secret path (format: secret/data/<project>/<env>/<service>)
        vault.hashicorp.com/agent-inject-secret-config: 'secret/data/onel/staging/myapp'

        # Template: iterate all keys dynamically (no need to list each key!)
        vault.hashicorp.com/agent-inject-template-config: |
          {{- with secret "secret/data/onel/staging/myapp" -}}
            {{- range $k, $v := .Data.data }}
               {{ $k }}="{{ $v }}"
            {{- end }}
          {{- end }}

        # Custom file name (default is "config")
        vault.hashicorp.com/agent-inject-file-config: '.env'

        # Custom path (default is /vault/secrets/ - this is the standard path)
        vault.hashicorp.com/secret-volume-path: '/vault/secrets/'
    spec:
      serviceAccountName: myapp-sa
      containers:
        - name: myapp
          image: myapp:latest
```

**Kết quả:** Secrets được render vào `/vault/secrets/.env`:
```bash
DB_HOST="postgres.example.com"
DB_USER="myapp"
DB_PASSWORD="supersecret123"
API_KEY="sk-xxxxxxxxxxxx"
# ... tất cả keys trong Vault secret
```

> **Important:** App needs to read env from `/vault/secrets/.env`, not from system env variables.

---

## Secret Updates and Pod Restart

### How Vault Agent Handles Updates

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    SECRET UPDATE FLOW                                   │
│                                                                         │
│  1. Update secret in Vault                                              │
│         │                                                               │
│         ▼                                                               │
│  2. Vault Agent (sidecar) detects change via TTL/polling                │
│         │                                                               │
│         ▼                                                               │
│  3. Agent re-renders file at /vault/secrets/.env                        │
│         │                                                               │
│         ▼                                                               │
│  4. App container DOES NOT auto-reload ❌                               │
│     (env already loaded into memory at startup)                         │
│         │                                                               │
│         ▼                                                               │
│  5. POD RESTART REQUIRED to pick up new secrets                         │
└─────────────────────────────────────────────────────────────────────────┘
```

### Solutions for Secret Rotation

**Option 1: Manual Restart (Simple)**
```bash
# After updating secret in Vault
kubectl rollout restart deployment/myapp -n myapp
```

**Option 2: Use Reloader (Recommended)**

[Stakater Reloader](https://github.com/stakater/Reloader) watches for ConfigMap/Secret changes and triggers rolling restarts.

```yaml
# Add annotation to Deployment
metadata:
  annotations:
    reloader.stakater.com/auto: "true"
```

**Option 3: App-level Hot Reload**

Some apps support watching file changes (e.g., Spring Cloud Config, dotenv-watch):
```javascript
// Node.js example with chokidar
const chokidar = require('chokidar');
chokidar.watch('/vault/secrets/.env').on('change', () => {
  // Reload config
  require('dotenv').config({ path: '/vault/secrets/.env', override: true });
});
```

**Option 4: Use Init Container Only (No Sidecar)**

If you don't need live updates, use init container only:
```yaml
annotations:
  vault.hashicorp.com/agent-inject: "true"
  vault.hashicorp.com/agent-pre-populate-only: "true"  # No sidecar, init only
```

---

### 6.4 Helm Template Pattern (Onel d23-application)

Nếu bạn dùng Helm chart, có thể làm như Onel:

```yaml
# values.yaml
injectEnvironment:
  enabled: true
  envPath: '/app'        # Custom path
  envFileName: '.env'    # Custom filename

info:
  project: onel
  environment: staging
  service: myapp
```

```yaml
# templates/deployment.yaml
annotations:
  {{- if .Values.injectEnvironment.enabled }}
  vault.hashicorp.com/agent-inject: 'true'
  vault.hashicorp.com/role: '{{ .Values.nameOverride }}-role'
  vault.hashicorp.com/agent-inject-secret-config: 'secret/data/{{ .Values.info.project }}/{{ .Values.info.environment }}/{{ .Values.info.service }}'
  vault.hashicorp.com/agent-inject-template-config: |
    {{`{{- with secret "secret/data`}}/{{ .Values.info.project }}/{{ .Values.info.environment }}/{{ .Values.info.service }}{{`" -}}`}}
      {{`{{- range $k, $v := .Data.data }}`}}
         {{`{{ $k }}`}}="{{`{{ $v }}`}}"
      {{`{{- end }}`}}
    {{`{{- end }}`}}
  {{- if .Values.injectEnvironment.envPath }}
  vault.hashicorp.com/agent-inject-file-config: '{{ .Values.injectEnvironment.envFileName }}'
  vault.hashicorp.com/secret-volume-path: '{{ .Values.injectEnvironment.envPath }}'
  {{- end }}
  {{- end }}
```

> **Note:** `{{` ` ` `}}` là cách escape Go template trong Helm template.

### 6.5 Apply and Verify

```bash
kubectl apply -f myapp-deployment.yaml

# Check pod (should have 2 containers: myapp + vault-agent)
kubectl get pods -n myapp
# NAME                    READY   STATUS    RESTARTS   AGE
# myapp-xxx-yyy           2/2     Running   0          30s

# Check injected secrets (custom path)
kubectl exec -it deploy/myapp -n myapp -c myapp -- cat /app/.env
# DB_HOST="postgres.example.com"
# DB_USER="myapp"
# DB_PASSWORD="supersecret123"
# API_KEY="sk-xxxxxxxxxxxx"

# Or default path
kubectl exec -it deploy/myapp -n myapp -c myapp -- cat /vault/secrets/config
```

### 6.6 Alternative: Source as Environment Variables

```yaml
annotations:
  vault.hashicorp.com/agent-inject: "true"
  vault.hashicorp.com/role: "myapp-role"
  vault.hashicorp.com/agent-inject-secret-env: "secret/data/onel/staging/myapp"
  vault.hashicorp.com/agent-inject-template-env: |
    {{- with secret "secret/data/onel/staging/myapp" -}}
    {{- range $k, $v := .Data.data }}
    export {{ $k }}="{{ $v }}"
    {{- end }}
    {{- end }}
```

Then in container:
```yaml
command: ["sh", "-c", "source /vault/secrets/env && exec your-app"]
```

---

## Common Annotations Reference

| Annotation | Description | Example |
|------------|-------------|---------|
| `vault.hashicorp.com/agent-inject` | Enable injection | `"true"` |
| `vault.hashicorp.com/role` | Vault role name | `"myapp"` |
| `vault.hashicorp.com/agent-inject-secret-<name>` | Secret path | `"secret/data/myapp/config"` |
| `vault.hashicorp.com/agent-inject-template-<name>` | Go template | See above |
| `vault.hashicorp.com/agent-pre-populate-only` | Inject once, no sidecar | `"true"` |
| `vault.hashicorp.com/agent-init-first` | Wait for secrets before app starts | `"true"` |
| `vault.hashicorp.com/agent-inject-token` | Also inject Vault token | `"true"` |

---

## Troubleshooting

### Vault not unsealing

```bash
# Check vault status
kubectl exec -it vault-0 -n vault -- vault status

# Check logs for KMS errors
kubectl logs vault-0 -n vault

# Common issues:
# - IAM role not attached (check IRSA)
# - KMS key permissions
# - Wrong region in config
```

### Injector not working

```bash
# Check injector logs
kubectl logs -l app.kubernetes.io/name=vault-agent-injector -n vault

# Verify webhook
kubectl get mutatingwebhookconfigurations | grep vault

# Check pod annotations are correct
kubectl describe pod <pod-name> -n <namespace>
```

### Auth failures

```bash
# Test auth manually
kubectl exec -it vault-0 -n vault -- sh

# Check kubernetes auth config
vault read auth/kubernetes/config

# Test login with service account
vault write auth/kubernetes/login \
  role=myapp \
  jwt=@/var/run/secrets/kubernetes.io/serviceaccount/token
```

### Secret not found

```bash
# List secrets
vault kv list secret/

# Check exact path (note: kv-v2 uses secret/data/ prefix internally)
vault kv get secret/myapp/config

# Check policy allows access
vault policy read myapp-policy
```

---

## Quick Reference Commands

```bash
# Port-forward Vault UI
kubectl port-forward svc/vault-ui 8200:8200 -n vault
# Access: http://localhost:8200

# Seal Vault (emergency)
kubectl exec -it vault-0 -n vault -- vault operator seal

# Check HA status
kubectl exec -it vault-0 -n vault -- vault operator raft list-peers  # For Raft
kubectl exec -it vault-0 -n vault -- vault status  # Check HA mode

# Rotate root token
kubectl exec -it vault-0 -n vault -- vault token create -policy=root
```
