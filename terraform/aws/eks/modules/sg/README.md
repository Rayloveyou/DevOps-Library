# Security Groups Module

Tạo các Security Groups cho các tầng khác nhau trong hệ thống.

## Resources tạo ra

### 1. Public Security Group (`public_sg`)
Dùng cho: Bastion host, resources cần truy cập từ internet

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | 22 | TCP | white_list_ip |
| Ingress | 80 | TCP | 0.0.0.0/0 |
| Ingress | 443 | TCP | 0.0.0.0/0 |
| Ingress | 19405 | UDP | 0.0.0.0/0 |
| Egress | All | All | 0.0.0.0/0 |

### 2. ALB Security Group (`alb_sg`)
Dùng cho: Application Load Balancer

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | 80 | TCP | 0.0.0.0/0 |
| Ingress | 443 | TCP | 0.0.0.0/0 |
| Egress | All | All | 0.0.0.0/0 |

### 3. Private Security Group (`private_sg`)
Dùng cho: EKS nodes, internal services

| Direction | Port | Protocol | Source |
|-----------|------|----------|--------|
| Ingress | All | All | self (private_sg) |
| Ingress | All | All | public_sg |
| Ingress | All | All | alb_sg |
| Egress | All | All | 0.0.0.0/0 |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `vpc` | string | VPC ID |
| `white_list_ip` | list(string) | Danh sách IP được phép SSH |

## Outputs

| Name | Mô tả |
|------|-------|
| `public_sg_id` | ID của public security group |
| `private_sg_id` | ID của private security group |
| `alb_sg_id` | ID của ALB security group |

## Lưu ý bảo mật

### White List IP
- **Production**: Giới hạn `white_list_ip` đến IP của team
- **Development**: Có thể dùng `0.0.0.0/0` nhưng không khuyến khích

### Port 19405/UDP
Port này dùng cho DNS service của OneDNS. Nếu không cần có thể xóa rule.
