resource "aws_iam_policy" "backend_s3_access" {
  name = "${var.project_name}-${var.environment}-backend-s3-access"

  description = "Scoped S3 access for the backend application"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ListApplicationPrefixes"
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = module.assets.bucket_arn

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "products/*",
              "uploads/*"
            ]
          }
        }
      },
      {
        Sid    = "ManageApplicationObjects"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts"
        ]

        Resource = [
          "${module.assets.bucket_arn}/products/*",
          "${module.assets.bucket_arn}/uploads/*"
        ]
      },
      {
        Sid    = "UseApplicationBucketKMSKey"
        Effect = "Allow"

        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]

        Resource = (
          data.terraform_remote_state.security.outputs.data_kms_key_arn
        )

        Condition = {
          StringEquals = {
            "kms:ViaService" = "s3.${var.aws_region}.amazonaws.com"

            "kms:EncryptionContext:aws:s3:arn" = (
              module.assets.bucket_arn
            )
          }
        }
      }
    ]
  })

  tags = {
    Component = "backend"
    Purpose   = "object-storage-access"
  }
}