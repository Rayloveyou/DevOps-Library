# RDS Module

Tạo PostgreSQL RDS instance dùng làm backend storage cho HashiCorp Vault.

## Resources tạo ra

- RDS PostgreSQL instance
- DB subnet group
- Security group

## Cấu hình mặc định

| Setting | Value |
|---------|-------|
| Engine | PostgreSQL 14.17 |
| Instance Type | db.t4g.micro |
| Storage | 50GB gp3 |
| Port | 5432 |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `rds_admin_user` | string | Username admin |
| `rds_admin_pw` | string | Password admin |
| `vpc_id` | string | VPC ID |
| `subnet_ids` | list(string) | Private subnet IDs |
| `public_sg_id` | string | Public security group ID |
| `private_sg_id` | string | Private security group ID |
| `eks_security_group_ids` | list(string) | EKS security group IDs |

## Outputs

| Name | Mô tả |
|------|-------|
| `rds_endpoint` | RDS endpoint |
| `rds_port` | RDS port (5432) |

## Security Group

Cho phép kết nối từ:
- Public security group
- Private security group
- EKS cluster & node security groups

## Vault config

```hcl
storage "postgresql" {
  connection_url = "postgres://user:pass@endpoint:5432/vault?sslmode=require"
  ha_enabled     = "true"
}
```

## Lưu ý

- `eks_security_group_ids` cần thiết để Vault pods kết nối được
- Chi phí: db.t4g.micro ~$12/tháng
- **KHÔNG commit** password vào git
