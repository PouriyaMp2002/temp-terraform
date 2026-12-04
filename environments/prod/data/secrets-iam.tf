resource "aws_iam_policy" "backend_database_secret_read" {
  name = "${var.project_name}-${var.environment}-backend-db-secret-read"

  description = "Allow the backend to read its own database credentials"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadBackendDatabaseSecret"
        Effect = "Allow"

        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]

        Resource = aws_secretsmanager_secret.backend_database.arn
      },
      {
        Sid    = "DecryptBackendDatabaseSecret"
        Effect = "Allow"

        Action = [
          "kms:Decrypt"
        ]

        Resource = (
          data.terraform_remote_state.security.outputs.data_kms_key_arn
        )

        Condition = {
          StringEquals = {
            "kms:ViaService" = "secretsmanager.${var.aws_region}.amazonaws.com"

            "kms:EncryptionContext:SecretARN" = (
              aws_secretsmanager_secret.backend_database.arn
            )
          }
        }
      }
    ]
  })

  tags = {
    Component = "backend"
    Purpose   = "secret-access"
  }
}