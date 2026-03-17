# Route53-CloudFront Module

Tạo CloudFront distribution cho API traffic với wildcard SSL certificate.

## Resources tạo ra

- ACM Certificate (us-east-1 cho CloudFront)
- Route53 DNS validation records
- CloudFront distribution
- Route53 A record (alias to CloudFront)

## Cấu hình

| Setting | Value |
|---------|-------|
| Domain | *.stg.fulgo.co.kr |
| Origin | ALB endpoint |
| Origin Protocol | HTTPS only |
| Viewer Protocol | Redirect to HTTPS |
| Price Class | PriceClass_200 |
| Origin Shield | ap-northeast-2 |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `aws_region` | string | AWS region |
| `root_domain` | string | Root domain |
| `dns_host_zone` | string | Route53 hosted zone ID |

## Outputs

| Name | Mô tả |
|------|-------|
| `cloudfront_cert_arn` | CloudFront certificate ARN (us-east-1) |
| `cloudfront_distribution_id` | CloudFront distribution ID |
| `cloudfront_domain_name` | CloudFront domain name |

## Cập nhật ALB Domain

Sau khi ALB được tạo (từ EKS Ingress), cập nhật `main.tf`:

```hcl
locals {
  alb_domain_name = "onedns-alb-ingress-xxx.ap-northeast-2.elb.amazonaws.com"
}
```

## Flow

```
User Request
    ↓
*.stg.fulgo.co.kr (Route53)
    ↓
CloudFront (HTTPS, caching)
    ↓
ALB (HTTPS)
    ↓
EKS Services
```

## Lưu ý

- Certificate phải ở **us-east-1** cho CloudFront
- Cần cập nhật `alb_domain_name` sau khi ALB được tạo
- Chi phí: Pay per request + data transfer
