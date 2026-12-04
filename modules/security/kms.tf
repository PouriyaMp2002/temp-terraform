resource "aws_kms_key" "data" {
  description = "Encryption key for ${local.name_prefix} data infrastructure"

  key_usage                = "ENCRYPT_DECRYPT"
  customer_master_key_spec = "SYMMETRIC_DEFAULT"

  enable_key_rotation     = true
  rotation_period_in_days = 365
  deletion_window_in_days = 30

  policy = data.aws_iam_policy_document.kms.json

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name    = "${local.name_prefix}-data-key"
    Purpose = "Application data encryption"
  }
}

data "aws_iam_policy_document" "kms" {
  statement {
    sid    = "EnableIAMPermissions"
    effect = "Allow"

    principals {
      type = "AWS"

      identifiers = [
        "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"
      ]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_kms_alias" "data" {
  name          = "alias/${local.name_prefix}-data"
  target_key_id = aws_kms_key.data.key_id
}