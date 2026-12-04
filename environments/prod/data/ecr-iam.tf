resource "aws_iam_policy" "cicd_ecr_access" {
  name = "${var.project_name}-${var.environment}-cicd-ecr-access"

  description = "Allow CI/CD to push and pull application images"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AuthenticateToECR"
        Effect = "Allow"

        Action = [
          "ecr:GetAuthorizationToken"
        ]

        Resource = "*"
      },
      {
        Sid    = "PushAndPullApplicationImages"
        Effect = "Allow"

        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage"
        ]

        Resource = values(module.ecr.repository_arns)
      },
      {
        Sid    = "InspectApplicationImages"
        Effect = "Allow"

        Action = [
          "ecr:DescribeImages",
          "ecr:DescribeImageScanFindings",
          "ecr:ListImages"
        ]

        Resource = values(module.ecr.repository_arns)
      }
    ]
  })

  tags = {
    Component = "cicd"
    Purpose   = "container-registry-access"
  }
}