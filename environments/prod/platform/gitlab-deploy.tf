variable "github_deploy_subject" {
  description = "Exact GitHub deployment OIDC subject"
  type        = string
  default     = null
}

locals {
  github_deploy_enabled = var.github_deploy_subject != null
}

data "aws_iam_openid_connect_provider" "github_deploy" {
  count = local.github_deploy_enabled ? 1 : 0

  url = "https://token.actions.githubusercontent.com"
}

data "aws_caller_identity" "deployment" {}

resource "aws_iam_role" "github_deploy" {
  count = local.github_deploy_enabled ? 1 : 0

  name = "${var.project_name}-${var.environment}-github-deploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = data.aws_iam_openid_connect_provider.github_deploy[0].arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = var.github_deploy_subject
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "github_deploy" {
  count = local.github_deploy_enabled ? 1 : 0

  name = "application-deployment"
  role = aws_iam_role.github_deploy[0].name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = ["eks:DescribeCluster"]
        Resource = module.eks.cluster_arn
      },
      {
        Effect = "Allow"

        Action = [
          "ecr:DescribeImages",
          "ecr:DescribeImageScanFindings"
        ]

        Resource = [
          for service in ["frontend", "backend"] :
          "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.deployment.account_id}:repository/${var.project_name}/${var.environment}/${service}"
        ]
      }
    ]
  })
}

resource "aws_eks_access_entry" "github_deploy" {
  count = local.github_deploy_enabled ? 1 : 0

  cluster_name      = module.eks.cluster_name
  principal_arn     = aws_iam_role.github_deploy[0].arn
  kubernetes_groups = ["platform-release-deployer"]
  type              = "STANDARD"
}

output "github_deploy_role_arn" {
  value = try(aws_iam_role.github_deploy[0].arn, null)
}
