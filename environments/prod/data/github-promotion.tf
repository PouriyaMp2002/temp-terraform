variable "github_promotion_subject" {
  description = "Exact GitHub production promotion OIDC subject"
  type        = string
  default     = null
}

locals {
  github_promotion_enabled = var.github_promotion_subject != null
}

data "aws_iam_openid_connect_provider" "github_promotion" {
  count = local.github_promotion_enabled ? 1 : 0

  url = "https://token.actions.githubusercontent.com"
}

data "aws_caller_identity" "promotion" {}

resource "aws_iam_role" "github_promotion" {
  count = local.github_promotion_enabled ? 1 : 0

  name = "${var.project_name}-prod-github-promotion-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = data.aws_iam_openid_connect_provider.github_promotion[0].arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = var.github_promotion_subject
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "promotion_ecr" {
  count = local.github_promotion_enabled ? 1 : 0

  role       = aws_iam_role.github_promotion[0].name
  policy_arn = aws_iam_policy.cicd_ecr_access.arn
}

resource "aws_iam_role_policy" "promotion_read_dev" {
  count = local.github_promotion_enabled ? 1 : 0

  name = "read-approved-development-images"
  role = aws_iam_role.github_promotion[0].name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:DescribeImages",
        "ecr:DescribeImageScanFindings"
      ]

      Resource = [
        for service in ["frontend", "backend"] :
        "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.promotion.account_id}:repository/${var.project_name}/dev/${service}"
      ]
    }]
  })
}

output "github_promotion_role_arn" {
  value = try(aws_iam_role.github_promotion[0].arn, null)
}