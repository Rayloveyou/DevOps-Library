# Hướng dẫn cài đặt hệ thống DevOps

## Giới thiệu
File này hướng dẫn từng bước cài đặt các thành phần quan trọng cho hệ thống DevOps trên Kubernetes:
- **Cluster Autoscaler**: Tự động scale EKS node groups
- **ArgoCD**: Quản lý GitOps cho Kubernetes
- **AWS Load Balancer Controller**: Quản lý ALB/NLB
- **Vault**: Quản lý secrets và cấp phát credentials an toàn

---

## Yêu cầu trước khi bắt đầu
- Đã cài đặt **kubectl** và kết nối tới cluster Kubernetes
- Đã cài đặt **Helm** (v3+)
- Có quyền admin trên cluster

---

## 1. Cài đặt Cluster Autoscaler (CẦN CÀI ĐẦU TIÊN)

Cluster Autoscaler cần được cài đặt trước để có thể tự động scale nodes khi cần thiết.

### Cài đặt:
```bash
helm install cluster-autoscaler ../charts/cluster-autoscaler \
  -n kube-system \
  -f ../charts/cluster-autoscaler/values/cluster-autoscaler.yaml
```

### Kiểm tra:
```bash
kubectl get pods -n kube-system -l "app.kubernetes.io/name=aws-cluster-autoscaler"
kubectl logs -n kube-system deployment/cluster-autoscaler-aws-cluster-autoscaler --tail=50
```

> **Lưu ý**: IRSA role đã được tạo sẵn trong Terraform (`infrastructure/modules/eks/irsa.tf`)

---

## 2. Cài đặt AWS Load Balancer Controller

AWS Load Balancer Controller quản lý ALB/NLB cho Ingress resources.

### 2.1. Cài đặt CRDs:
```bash
helm install aws-load-balancer-controller-crds ../charts/aws-load-balancer-controller-crds \
  -n kube-system
```

### 2.2. Tạo namespace và cài đặt Controller:
```bash
kubectl create namespace ingress-master

helm install aws-load-balancer-controller ../charts/aws-load-balancer-controller \
  -n ingress-master \
  -f ../charts/aws-load-balancer-controller/values/aws-load-balancer-controller.yaml
```

### 2.3. Kiểm tra:
```bash
kubectl get deployment -n ingress-master aws-load-balancer-controller
kubectl logs -n ingress-master deployment/aws-load-balancer-controller --tail=50
```

> **Lưu ý**: IRSA role đã được tạo sẵn trong Terraform (`infrastructure/modules/eks/irsa.tf`)

---

## 3. Cài đặt ArgoCD
```bash
helm install argocd ../charts/argo-cd -n argocd --create-namespace
```
- Tạo namespace `argocd` và cài đặt ArgoCD từ local chart.

### Lấy mật khẩu admin ban đầu:
```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```
- Sử dụng mật khẩu này để đăng nhập giao diện web của ArgoCD.

---

## 3.1. Khởi tạo cấu hình ArgoCD
```bash
kubectl apply -f ../initialize/01-argocd-config
```
- Áp dụng các cấu hình ban đầu cho ArgoCD (project, application, repo, ...).

---

## 4. Khởi tạo Vault
```bash
kubectl exec -it vault-0 -n security -- vault operator init
```
- Khởi tạo Vault lần đầu tiên (lưu lại các unseal key và root token).

### Unseal Vault:
```bash
kubectl exec -it vault-0 -n security -- vault operator unseal
```
- Lặp lại lệnh này với các unseal key cho đến khi Vault được mở khóa.

---

## 5. Cấu hình Vault cho Kubernetes

### Kích hoạt secrets engine:
```bash
kubectl exec -it vault-0 -n security -- vault secrets enable -path=secret kv-v2
```

### Kích hoạt Kubernetes Auth:
```bash
kubectl exec -it vault-0 -n security -- vault auth enable kubernetes
```

### Kích hoạt Userpass Auth (tùy chọn):
```bash
kubectl exec -it vault-0 -n security -- vault auth enable userpass
```

### Cấu hình kết nối Vault với Kubernetes:
```bash
kubectl exec -it vault-0 -n security -- vault write auth/kubernetes/config \
    kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443" \
    kubernetes_ca_cert=@/var/run/secrets/kubernetes.io/serviceaccount/ca.crt \
    token_reviewer_jwt=@/var/run/secrets/kubernetes.io/serviceaccount/token
```

---

## Lưu ý & Best Practices
- **Bảo mật**: Luôn lưu trữ các secret, token, unseal key ở nơi an toàn.
- **Backup**: Thường xuyên backup cấu hình và dữ liệu Vault.
- **Kiểm tra logs**: Theo dõi logs của các pod để phát hiện lỗi sớm.
- **Tài liệu tham khảo**: Xem thêm tài liệu chính thức của từng thành phần để hiểu sâu hơn.

---

## Troubleshooting
- Nếu gặp lỗi khi apply manifest, kiểm tra lại version của Helm, kubectl và quyền truy cập cluster.
- Đảm bảo các CRDs đã được cài đặt trước khi deploy các controller tương ứng.

---

Chúc bạn cài đặt thành công hệ thống DevOps hiện đại trên Kubernetes! Nếu có thắc mắc, hãy tham khảo tài liệu chính thức hoặc liên hệ team DevOps.

---

Lưu ý: Bạn nên bổ sung thêm hướng dẫn về cấu hình chi tiết cho từng thành phần (ví dụ: values.yaml cho Helm chart) nếu muốn người mới dễ dàng tùy biến hơn.
