locals {
  backend_namespace       = "application"
  backend_service_account = "backend-sa"
}

resource "aws_iam_role" "backend" {
  name = "${var.project_name}-${var.environment}-backend-role"

  description = "IAM role for the backend Kubernetes application"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "pods.eks.amazonaws.com"
        }

        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]

        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes-namespace" = (
              local.backend_namespace
            )

            "aws:RequestTag/kubernetes-service-account" = (
              local.backend_service_account
            )

            "aws:RequestTag/eks-cluster-arn" = (
              module.eks.cluster_arn
            )
          }
        }
      }
    ]
  })

  tags = {
    Component = "backend"
    Purpose   = "application-pod-identity"
  }
}

resource "aws_iam_role_policy_attachment" "backend_secrets" {
  role = aws_iam_role.backend.name

  policy_arn = (
    data.terraform_remote_state.data.outputs.backend_database_secret_policy_arn
  )
}

resource "aws_iam_role_policy_attachment" "backend_s3" {
  role = aws_iam_role.backend.name

  policy_arn = (
    data.terraform_remote_state.data.outputs.backend_s3_policy_arn
  )
}