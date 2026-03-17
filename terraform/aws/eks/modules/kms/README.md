# KMS Module

Tạo KMS key cho mã hóa dữ liệu, chủ yếu dùng cho Vault auto-unseal.

## Resources tạo ra

- KMS Key với auto-rotation
- KMS Alias
- IAM Policy cho phép sử dụng key

## Cấu hình

```hcl
resource "aws_kms_key" "master_key" {
  description             = "${var.project} KMS master key"
  key_usage               = "ENCRYPT_DECRYPT"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}
```

## Variables

| Name | Type | Mô tả |
|------|------|-------|
| `project` | string | Tên project |

## Outputs

| Name | Mô tả |
|------|-------|
| `master_key_arn` | ARN của KMS key |
| `kms_access_policy_arn` | ARN của IAM policy để access KMS |

## Sử dụng

### Vault Auto-Unseal
KMS key được dùng trong Vault config để tự động unseal:

```hcl
seal "awskms" {
  region     = "ap-northeast-2"
  kms_key_id = "<kms_key_arn>"
}
```

### IAM Policy
Policy `UseKMSPolicy` cho phép:
- `kms:Encrypt`
- `kms:Decrypt`
- `kms:DescribeKey`
- `kms:GenerateDataKey*`

## Lưu ý

- Key rotation tự động bật (mỗi năm)
- Deletion window 10 ngày - cẩn thận khi destroy
- Chi phí: $1/tháng/key + $0.03/10,000 requests
