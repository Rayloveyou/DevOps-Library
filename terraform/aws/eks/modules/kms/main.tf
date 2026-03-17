resource "aws_kms_key" "master_key" {
  description             = "${var.project} KMS master key"
  key_usage               = "ENCRYPT_DECRYPT"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

resource "aws_kms_alias" "example" {
  name          = "alias/${var.project}-kms-key"
  target_key_id = aws_kms_key.master_key.id
}

data "aws_iam_policy_document" "use_kms" {
  statement {
    effect = "Allow"

    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:DescribeKey",
      "kms:GenerateDataKey*"
    ]

    resources = [
      aws_kms_key.master_key.arn
    ]
  }
}

resource "aws_iam_policy" "use_kms" {
  name        = "UseKMSPolicy"
  description = "Allow service can use KMS key"
  policy      = data.aws_iam_policy_document.use_kms.json
}
