# Keycloak Identity Management

Keycloak là một giải pháp identity và access management mã nguồn mở, cung cấp Single Sign-On (SSO), authentication và authorization.

## Cấu trúc

- **Keycloak Server**: Identity server chính
- **PostgreSQL**: Database backend
- **Custom Theme**: SotaMed theme

## Cài đặt với Helm

### 1. Chuẩn bị

```bash
# Tạo namespace
kubectl create namespace tool

# Tạo secret cho database
kubectl create secret generic keycloak-db-secret \
  --from-literal=POSTGRES_PASSWORD=your_password \
  -n tool
```

### 2. Cài đặt

```bash
# Cài đặt với cấu hình mặc định
helm install keycloak ./MedAI-argo-apps/tool/keycloak -n tool

# Cài đặt với cấu hình tùy chỉnh
helm install keycloak ./MedAI-argo-apps/tool/keycloak \
  -n tool \
  -f ./MedAI-argo-apps/tool/keycloak/overrides/values.yaml
```

### 3. Kiểm tra trạng thái

```bash
# Kiểm tra pods
kubectl get pods -n tool -l app.kubernetes.io/name=keycloak

# Kiểm tra services
kubectl get svc -n tool -l app.kubernetes.io/name=keycloak

# Kiểm tra ingress
kubectl get ingress -n tool
```

### 4. Truy cập

- **Web UI**: https://keycloak.tool.svc.cluster.local:8080
- **Admin Console**: https://keycloak.tool.svc.cluster.local:8080/admin
- **Default Admin**: admin/admin

### 5. Cấu hình

Các cấu hình chính trong `overrides/values.yaml`:

```yaml
# Database configuration
postgresql:
  auth:
    postgresPassword: "your_password"
    database: "keycloak"

# Keycloak configuration
keycloak:
  replicas: 1
  image:
    tag: "22.0.5"
  
# Ingress configuration
ingress:
  enabled: true
  hosts:
    - host: keycloak.tool.svc.cluster.local
      paths:
        - path: /
          pathType: Prefix
```

### 6. Custom Theme

Keycloak được cấu hình với SotaMed custom theme:

```yaml
extraVolumes:
  - name: theme
    configMap:
      name: keycloak-theme
extraVolumeMounts:
  - name: theme
    mountPath: /opt/keycloak/themes/sotamed
```

### 7. Troubleshooting

```bash
# Xem logs
kubectl logs -n tool -l app.kubernetes.io/name=keycloak

# Kiểm tra database connection
kubectl exec -n tool -it keycloak-0 -- /bin/bash
# Trong container: /opt/keycloak/bin/kc.sh build

# Port forward để test
kubectl port-forward -n tool svc/keycloak 8080:8080
```

### 8. Upgrade

```bash
helm upgrade keycloak ./MedAI-argo-apps/tool/keycloak \
  -n tool \
  -f ./MedAI-argo-apps/tool/keycloak/overrides/values.yaml
```

### 9. Uninstall

```bash
helm uninstall keycloak -n tool
```
