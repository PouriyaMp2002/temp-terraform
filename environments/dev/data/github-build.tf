variable "github_oidc_subject" {
  description = "Exact trusted GitHub OIDC subject"
  type        = string

  validation {
    condition = (
      startswith(var.github_oidc_subject, "repo:") &&
      !strcontains(var.github_oidc_subject, "*") &&
      !strcontains(var.github_oidc_subject, "?")
    )

    error_message = "Use an exact repository and branch subject."
  }
}

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

resource "aws_iam_role" "github_build" {
  name = "${var.project_name}-${var.environment}-github-build-role"

  description = "GitHub Actions container build identity"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = (
            data.aws_iam_openid_connect_provider.github.arn
          )
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = (
              "sts.amazonaws.com"
            )

            "token.actions.githubusercontent.com:sub" = (
              var.github_oidc_subject
            )
          }
        }
      }
    ]
  })

  tags = {
    Component = "cicd"
    Purpose   = "container-build"
  }
}

resource "aws_iam_role_policy_attachment" "github_ecr" {
  role = aws_iam_role.github_build.name

  policy_arn = aws_iam_policy.cicd_ecr_access.arn
}

output "github_build_role_arn" {
  value = aws_iam_role.github_build.arn
}