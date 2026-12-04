resource "aws_iam_role" "github_plan" {
  name = "${var.project_name}-${var.environment}-github-plan-role"

  assume_role_policy = aws_iam_role.github_build.assume_role_policy
}

resource "aws_iam_role_policy" "github_plan" {
  name = "terraform-development-plan"
  role = aws_iam_role.github_plan.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadInfrastructureMetadata"
        Effect = "Allow"

        Action = [
          "ec2:Describe*",
          "eks:Describe*",
          "eks:List*",
          "autoscaling:Describe*",
          "rds:Describe*",
          "rds:ListTagsForResource",
          "iam:Get*",
          "iam:List*",
          "kms:Describe*",
          "kms:List*",
          "kms:GetKeyPolicy",
          "kms:GetKeyRotationStatus",
          "s3:GetBucket*",
          "s3:GetEncryptionConfiguration",
          "s3:GetLifecycleConfiguration",
          "s3:GetReplicationConfiguration",
          "ecr:Describe*",
          "ecr:GetLifecyclePolicy",
          "ecr:GetRepositoryPolicy",
          "ecr:GetRegistryScanningConfiguration",
          "ecr:ListTagsForResource",
          "secretsmanager:DescribeSecret",
          "secretsmanager:GetResourcePolicy",
          "secretsmanager:ListSecrets",
          "secretsmanager:ListSecretVersionIds",
          "logs:Describe*",
          "logs:ListTagsForResource",
          "logs:ListTagsLogGroup",
          "codebuild:BatchGetProjects",
          "codeconnections:GetConnection",
          "sts:GetCallerIdentity"
        ]

        Resource = "*"
      },
      {
        Sid    = "ListDevelopmentState"
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = "arn:aws:s3:::${var.state_bucket_name}"

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "dev",
              "dev/*"
            ]
          }
        }
      },
      {
        Sid    = "ReadDevelopmentState"
        Effect = "Allow"

        Action = [
          "s3:GetObject"
        ]

        Resource = [
          for stack in ["network", "security", "data", "platform"] :
          "arn:aws:s3:::${var.state_bucket_name}/dev/${stack}/terraform.tfstate"
        ]
      },
      {
        Sid    = "ManageDevelopmentStateLocks"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = [
          for stack in ["network", "security", "data", "platform"] :
          "arn:aws:s3:::${var.state_bucket_name}/dev/${stack}/terraform.tfstate.tflock"
        ]
      }
    ]
  })
}

output "github_plan_role_arn" {
  value = aws_iam_role.github_plan.arn
}