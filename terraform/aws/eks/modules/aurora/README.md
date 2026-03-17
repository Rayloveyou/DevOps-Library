# Aurora Module

Tạo Amazon Aurora MySQL cluster với RDS Proxy cho connection pooling.

## Resources tạo ra

- Aurora MySQL cluster
- Aurora instances
- RDS Proxy
- DB subnet group
- Security group
- Parameter group
- Secrets Manager secret (credentials)
- IAM roles (monitoring, proxy)
- CloudWatch log group

## Cấu hình mặc định

| Setting | Value |
|---------|-------|
| Engine | aurora-mysql 8.0 |
| Instance Type | db.t4g.medium |
| Instance Count | 1 |
| Database Name | Onedns |
| Backup Retention | 7 days |
| Monitoring Interval | 60s |
| TLS Required | Yes (Proxy) |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `db_cluster_identifier` | string | Tên cluster |
| `master_username` | string | Username admin |
| `master_password` | string | Password admin |
| `db_name` | string | Tên database ban đầu |
| `instance_type` | string | Instance class |
| `instance_count` | number | Số instances |
| `engine` | string | Database engine |
| `engine_version` | string | Engine version |
| `vpc_id` | string | VPC ID |
| `private_subnet_ids` | list(string) | Private subnet IDs |

## Outputs

| Name | Mô tả |
|------|-------|
| `cluster_endpoint` | Writer endpoint |
| `cluster_reader_endpoint` | Reader endpoint |
| `proxy_endpoint` | RDS Proxy endpoint (khuyến nghị) |
| `secretsmanager_secret_arn` | Secrets Manager secret ARN |

## Endpoints

```
# Direct (không khuyến nghị)
onedns-db-cluster.cluster-xxx.ap-northeast-2.rds.amazonaws.com:3306

# RDS Proxy (khuyến nghị - connection pooling)
onedns-db-cluster-proxy.proxy-xxx.ap-northeast-2.rds.amazonaws.com:3306
```

## TypeORM config

```typescript
{
  type: 'mysql',
  host: process.env.DB_HOST, // RDS Proxy endpoint
  port: 3306,
  username: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: 'Onedns',
  ssl: { rejectUnauthorized: false }
}
```

## Lưu ý

- Password lưu trong Secrets Manager - **KHÔNG commit** vào git
- Chi phí: db.t4g.medium ~$60/tháng
- Production: tăng `instance_count`, bật `deletion_protection`
