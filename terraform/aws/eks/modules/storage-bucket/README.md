# Storage-Bucket Module

Tạo S3 bucket cho lưu trữ file/image với public read access.

## Resources tạo ra

- S3 bucket
- Bucket ownership controls
- Public access block (cho phép public policy)
- Bucket policy (public read)
- CORS configuration
- IAM user cho presigned URLs
- IAM access key

## Cấu hình

| Setting | Value |
|---------|-------|
| Public Read | Yes (objects) |
| CORS Methods | GET, PUT, POST, DELETE, HEAD |
| CORS Max Age | 3000s |

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |
| `name` | string | Bucket name suffix |
| `cors_allowed_origins` | list(string) | Allowed origins cho CORS |

## Outputs

| Name | Mô tả |
|------|-------|
| `bucket_name` | S3 bucket name |
| `bucket_arn` | S3 bucket ARN |
| `bucket_domain_name` | Bucket regional domain |
| `presigner_access_key_id` | IAM user access key |
| `presigner_secret_access_key` | IAM user secret key |

## Presigned URL

Backend sử dụng presigner credentials để tạo presigned URLs:

```typescript
const s3 = new S3Client({
  region: 'ap-northeast-2',
  credentials: {
    accessKeyId: process.env.S3_ACCESS_KEY,
    secretAccessKey: process.env.S3_SECRET_KEY
  }
});

const command = new PutObjectCommand({
  Bucket: 'onedns-dev',
  Key: 'uploads/image.jpg'
});

const url = await getSignedUrl(s3, command, { expiresIn: 3600 });
```

## Buckets hiện tại

| Bucket | Mục đích |
|--------|----------|
| `onedns-dev` | Development storage |
| `onedns-staging-storage` | Staging storage |

## Lưu ý

- Objects public read - không lưu sensitive data
- Presigner credentials là **sensitive** - lưu trong Vault/Secrets
- Chi phí: $0.023/GB/tháng (Standard)
