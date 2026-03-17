# MinIO Object Storage

MinIO là một object storage server tương thích với Amazon S3, cung cấp khả năng lưu trữ dữ liệu phân tán với hiệu suất cao.

## Cấu trúc

- **MinIO Server**: Object storage server
- **MinIO Console**: Web UI để quản lý
- **PostgreSQL**: Metadata storage

## Cài đặt với Helm

### 1. Chuẩn bị

```bash
# Tạo namespace
kubectl create namespace tool

# Tạo secret cho MinIO
kubectl create secret generic minio-secret \
  --from-literal=MINIO_ROOT_USER=minio \
  --from-literal=MINIO_ROOT_PASSWORD=123@1234 \
  -n tool
```

### 2. Cài đặt

```bash
# Cài đặt với cấu hình mặc định
helm install minio ./MedAI-argo-apps/tool/minio -n tool

# Cài đặt với cấu hình tùy chỉnh
helm install minio ./MedAI-argo-apps/tool/minio \
  -n tool \
  -f ./MedAI-argo-apps/tool/minio/overrides/values.yaml
```

### 3. Kiểm tra trạng thái

```bash
# Kiểm tra pods
kubectl get pods -n tool -l app.kubernetes.io/name=minio

# Kiểm tra services
kubectl get svc -n tool -l app.kubernetes.io/name=minio

# Kiểm tra PVC
kubectl get pvc -n tool -l app.kubernetes.io/name=minio
```

### 4. Truy cập

- **MinIO Console**: http://minio.tool.svc.cluster.local:9001
- **MinIO API**: http://minio.tool.svc.cluster.local:9000
- **Default Credentials**: minio/123@1234

### 5. Cấu hình

Các cấu hình chính trong `overrides/values.yaml`:

```yaml
# MinIO configuration
auth:
  rootUser: "minio"
  rootPassword: "123@1234"

# Storage configuration
persistence:
  enabled: true
  size: 10Gi
  storageClass: "vngcloud-ssd-3000-delete"

# Service configuration
service:
  type: ClusterIP
  ports:
    api: 9000
    console: 9001
```

### 6. Bucket Setup

Sau khi cài đặt, cần tạo bucket cho các service khác:

```bash
# Port forward để truy cập MinIO
kubectl port-forward -n tool svc/minio 9000:9000

# Sử dụng MinIO client hoặc web console để tạo bucket:
# - loki (cho Loki logs)
# - grafana (cho Grafana data)
# - tempo (cho Tempo traces)
```

### 7. Troubleshooting

```bash
# Xem logs
kubectl logs -n tool -l app.kubernetes.io/name=minio

# Kiểm tra MinIO health
kubectl exec -n tool -it minio-0 -- mc admin info local

# Kiểm tra buckets
kubectl exec -n tool -it minio-0 -- mc ls local

# Port forward để test
kubectl port-forward -n tool svc/minio 9000:9000
kubectl port-forward -n tool svc/minio 9001:9001
```

### 8. Upgrade

```bash
helm upgrade minio ./MedAI-argo-apps/tool/minio \
  -n tool \
  -f ./MedAI-argo-apps/tool/minio/overrides/values.yaml
```

### 9. Uninstall

```bash
helm uninstall minio -n tool
```

### 10. Backup & Restore

```bash
# Backup MinIO data
kubectl exec -n tool -it minio-0 -- mc mirror local/ /backup/

# Restore MinIO data
kubectl exec -n tool -it minio-0 -- mc mirror /backup/ local/
```
