# Ingress Configuration Deployment Guide

Hướng dẫn deploy Ingress Controllers bằng Helm Chart.

## Prerequisites

- kubectl configured với EKS cluster
- Helm 3 installed
- IAM role cho AWS Load Balancer Controller đã được tạo

## Deployment Steps

### 1. Tạo Namespace

```bash
kubectl create namespace ingress-master
```

### 2. Deploy AWS Load Balancer Controller

#### 2.1. Install CRDs

```bash
kubectl apply -k ../../charts/aws-load-balancer-controller-crds/templates
```

Hoặc:

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.13.4/config/crd/bases/elbv2.k8s.aws_ingressclassparams.yaml
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.13.4/config/crd/bases/elbv2.k8s.aws_targetgroupbindings.yaml
```

#### 2.2. Deploy Controller

```bash
helm upgrade --install aws-load-balancer-controller \
  ../../charts/aws-load-balancer-controller \
  --namespace ingress-master \
  --values ../../charts/aws-load-balancer-controller/values/aws-load-balancer-controller.yaml \
  --wait \
  --timeout 5m
```

#### 2.3. Verify Deployment

```bash
kubectl get deployment -n ingress-master aws-load-balancer-controller
kubectl logs -n ingress-master deployment/aws-load-balancer-controller
```

### 3. Deploy Ingress NGINX Controller

#### 3.1. Deploy Controller

```bash
helm upgrade --install ingress-nginx \
  ../../charts/ingress-nginx \
  --namespace ingress-master \
  --values ../../charts/ingress-nginx/values/ingress-nginx.yaml \
  --wait \
  --timeout 5m
```

#### 3.2. Verify Deployment

```bash
kubectl get deployment -n ingress-master ingress-nginx-controller
kubectl get svc -n ingress-master ingress-nginx-controller
```

### 4. Deploy Kong Ingress Controller

#### 4.1. Deploy Controller

```bash
helm upgrade --install ingress-kong \
  ../../charts/ingress-kong \
  --namespace ingress-master \
  --values ../../charts/ingress-kong/values/ingress-kong.yaml \
  --wait \
  --timeout 5m
```

#### 4.2. Verify Deployment

```bash
kubectl get deployment -n ingress-master ingress-kong-kong
kubectl get svc -n ingress-master ingress-kong-kong-proxy
```

### 5. Verify IngressClasses

```bash
kubectl get ingressclass
```

Expected output:
```
NAME            CONTROLLER                      PARAMETERS   AGE
alb             ingress.k8s.aws/alb             <none>       1m
ingress-kong    ingress-controllers.konghq.com/kong  <none>   1m
ingress-nginx   k8s.io/ingress-nginx            <none>       1m
```

### 6. Deploy ALB Ingress Gateway

```bash
kubectl apply -f 1.ingress-gateway.yaml
```

### 7. Verify ALB Creation

```bash
kubectl get ingress -n ingress-master aws-alb-ingress
kubectl describe ingress -n ingress-master aws-alb-ingress
```

Kiểm tra ALB trong AWS Console:
- EC2 → Load Balancers → Tìm "OneDNS-ALB-Ingress"

## Check Status

### View All Resources

```bash
kubectl get all -n ingress-master
```

### Check Pods

```bash
kubectl get pods -n ingress-master
```

### Check Services

```bash
kubectl get svc -n ingress-master
```

### Check Ingress

```bash
kubectl get ingress -n ingress-master
```

## Troubleshooting

### AWS Load Balancer Controller Logs

```bash
kubectl logs -n ingress-master -l app.kubernetes.io/name=aws-load-balancer-controller --tail=100 -f
```

### NGINX Ingress Controller Logs

```bash
kubectl logs -n ingress-master -l app.kubernetes.io/name=ingress-nginx --tail=100 -f
```

### Kong Ingress Controller Logs

```bash
kubectl logs -n ingress-master -l app.kubernetes.io/name=kong --tail=100 -f
```

### Common Issues

#### 1. ALB Controller không tạo được ALB

Kiểm tra:
- IAM role có đủ permissions không
- ServiceAccount annotation đúng không
- VPC ID, Subnet IDs, Security Group IDs có đúng không

```bash
kubectl describe ingress -n ingress-master aws-alb-ingress
```

#### 2. NGINX/Kong Controller không start

```bash
kubectl describe pod -n ingress-master <pod-name>
kubectl logs -n ingress-master <pod-name>
```

#### 3. Ingress không route đúng

```bash
kubectl get ingress -A
kubectl describe ingress -n <namespace> <ingress-name>
```

## Uninstall

### Remove Ingress Resources

```bash
kubectl delete -f 1.ingress-gateway.yaml
```

### Uninstall Helm Releases

```bash
# Kong Ingress
helm uninstall ingress-kong -n ingress-master

# NGINX Ingress
helm uninstall ingress-nginx -n ingress-master

# AWS Load Balancer Controller
helm uninstall aws-load-balancer-controller -n ingress-master
```

### Delete CRDs (Optional)

```bash
kubectl delete crd ingressclassparams.elbv2.k8s.aws
kubectl delete crd targetgroupbindings.elbv2.k8s.aws
```

### Delete Namespace (Optional)

```bash
kubectl delete namespace ingress-master
```

## Configuration Files

- `ingress-gateway.yaml` - ALB Ingress manifest
- Values files:
  - `../../charts/aws-load-balancer-controller/values/aws-load-balancer-controller.yaml`
  - `../../charts/ingress-nginx/values/ingress-nginx.yaml`
  - `../../charts/ingress-kong/values/ingress-kong.yaml`

## Notes

- ALB sử dụng ACM certificate: `arn:aws:acm:ap-northeast-2:651706741325:certificate/2599bdb5-f1bd-4afb-b9ec-d3eb33b92d5c`
- Tất cả HTTP traffic sẽ redirect sang HTTPS (443)
- ALB route traffic đến NGINX và Kong controllers dựa trên hostname
- NGINX và Kong controllers route traffic đến các pods dựa trên Ingress rules

## Architecture

```
Internet
   ↓
AWS ALB (ACM SSL Termination)
   ↓ (HTTP/80)
   ├── ingress-nginx-controller (wms.stg.fulgo.co.kr, *.stg.fulgo.co.kr)
   │      ↓
   │   Application Pods
   │
   └── ingress-kong-kong-proxy (api.stg.fulgo.co.kr)
          ↓
       Application Pods
```
