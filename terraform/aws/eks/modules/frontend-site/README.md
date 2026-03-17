# Frontend-Site Module

Tạo S3 bucket + CloudFront để host static website (SPA).

## Resources tạo ra

- S3 bucket (private)
- CloudFront Origin Access Identity (OAI)
- S3 bucket policy (OAI access)
- CloudFront distribution
- Route53 A record
- IAM policy cho CI/CD deployment

## Cấu hình

| Setting | Value |
|---------|-------|
| Default Root Object | index.html |
| Error Pages | 403, 404 → /index.html (SPA) |
| Viewer Protocol | Redirect to HTTPS |
| Price Class | PriceClass_200 |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `name` | string | Tên site |
| `cdn_domain_name` | string | Domain cho site |
| `cdn_cert_arn` | string | ACM certificate ARN |
| `dns_host_zone` | string | Route53 hosted zone ID |

## Outputs

| Name | Mô tả |
|------|-------|
| `bucket_name` | S3 bucket name |
| `cloudfront_distribution_id` | CloudFront distribution ID |
| `s3_deploy_static_policy_arn` | IAM policy ARN cho deployment |

## Deploy từ CI/CD

```bash
# Sync files
aws s3 sync ./dist s3://<bucket_name> --delete

# Invalidate cache
aws cloudfront create-invalidation \
  --distribution-id <distribution_id> \
  --paths "/*"
```

## SPA Routing

Custom error responses redirect 403/404 về `/index.html` để hỗ trợ client-side routing.

## Lưu ý

- S3 bucket **không public** - chỉ CloudFront access qua OAI
- Certificate phải match với `cdn_domain_name`
- Sử dụng certificate từ module `route53-cloudfront`
