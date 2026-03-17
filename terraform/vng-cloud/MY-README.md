# Terraform - VNG Cloud

## Overview

This directory is reserved for VNG Cloud (VKS/VPC/VLB) Terraform modules collected from SWAT-MedAI and other Sotatek projects.

## Status

The SWAT-MedAI project (`/SWAT-MedAI/Infra/`) did not contain Terraform code at collection time. Infrastructure was provisioned manually via VNG Cloud console and managed via Helm/ArgoCD GitOps. This directory is pre-structured for future Terraform additions.

## Planned Module Structure

```
vng-cloud/
├── modules/
│   ├── vke-cluster/       # VKS (VNG Kubernetes Engine) cluster
│   ├── vpc/               # VPC, subnets, security groups
│   ├── vlb/               # VNG Load Balancer
│   ├── vcr/               # VNG Container Registry
│   └── managed-database/  # vDB PostgreSQL
├── environments/
│   ├── prod/
│   └── stg/
└── MY-README.md
```

## VNG Cloud Provider Reference

```hcl
terraform {
  required_providers {
    vngcloud = {
      source  = "vngcloud/vngcloud"
      version = "~> 1.0"
    }
  }
}

provider "vngcloud" {
  client_id     = var.client_id      # from VNG Cloud IAM
  client_secret = var.client_secret  # from VNG Cloud IAM
}
```

## Key VNG Cloud Resources Used in SWAT-MedAI

| Resource | VNG Cloud Service | Notes |
|----------|-------------------|-------|
| Kubernetes cluster | VKS (VNG Kubernetes Engine) | Multi-node-pool with taints |
| Load Balancer | VLB | Provisioned by ingress-nginx via annotations |
| Container Registry | VCR (`vcr.vngcloud.vn`) | Private registry for all service images |
| Managed PostgreSQL | vDB | Used by Keycloak and dcm4chee |
| Block Storage | vStorage | Used as Kubernetes PVC (retain-storage-class) |

## Node Pool Pattern (SWAT-MedAI)

Three dedicated node pools with taints for workload isolation:

```
platform  - monitoring, logging, tracing, ArgoCD
app       - application workloads (RIS API, DICOM, etc.)
tool      - keycloak, minio, rabbitmq
```

Each pool uses Kubernetes taints (`dedicated=<pool>:NoSchedule`) and nodeSelector (`type: <pool>`).

## Security Notes

- All sensitive values (credentials, passwords, tokens) have been replaced with `<PLACEHOLDER>` patterns.
- Never commit real credentials. Use Kubernetes Secrets or external secret managers.
- VCR credentials should be stored as GitHub Actions secrets and Kubernetes imagePullSecrets.
