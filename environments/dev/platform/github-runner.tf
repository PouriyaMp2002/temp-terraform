variable "enable_github_runner" {
  type    = bool
  default = false
}

variable "github_runner_connection_arn" {
  type    = string
  default = ""
}

variable "github_runner_repository_url" {
  type    = string
  default = ""
}

variable "github_runner_actor_id" {
  type    = string
  default = ""
}

data "aws_caller_identity" "runner" {}

data "terraform_remote_state" "runner_network" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "${var.environment}/network/terraform.tfstate"
    region = var.aws_region
  }
}

locals {
  runner_name = "${var.project_name}-${var.environment}-deploy"

  runner_network = data.terraform_remote_state.runner_network.outputs

  runner_subnet_ids = values(
    local.runner_network.private_subnet_ids
  )

  runner_project_arn = "arn:aws:codebuild:${var.aws_region}:${data.aws_caller_identity.runner.account_id}:project/${local.runner_name}"
}

resource "aws_security_group" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  name        = "${local.runner_name}-sg"
  description = "Private CodeBuild deployment runner"

  vpc_id = local.runner_network.vpc_id

  tags = {
    Name = "${local.runner_name}-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "runner_https" {
  count = var.enable_github_runner ? 1 : 0

  security_group_id = aws_security_group.github_runner[0].id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_vpc_security_group_ingress_rule" "eks_from_runner" {
  count = var.enable_github_runner ? 1 : 0

  security_group_id = module.eks.cluster_security_group_id

  referenced_security_group_id = aws_security_group.github_runner[0].id

  description = "Allow CodeBuild runner to access private EKS API"

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_iam_role" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  name = "${local.runner_name}-runner-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "codebuild.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.runner.account_id
          "aws:SourceArn"     = local.runner_project_arn
        }
      }
    }]
  })
}

resource "aws_cloudwatch_log_group" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  name              = "/aws/codebuild/${local.runner_name}"
  retention_in_days = 7
}

resource "aws_iam_role_policy" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  name = "codebuild-runner-permissions"
  role = aws_iam_role.github_runner[0].name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ManageNetworkInterfaces"
        Effect = "Allow"

        Action = [
          "ec2:CreateNetworkInterface",
          "ec2:DeleteNetworkInterface",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribeSubnets",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeVpcs",
          "ec2:DescribeDhcpOptions"
        ]

        Resource = "*"
      },
      {
        Sid    = "NetworkInterfacePermission"
        Effect = "Allow"

        Action = [
          "ec2:CreateNetworkInterfacePermission"
        ]

        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.runner.account_id}:network-interface/*"

        Condition = {
          StringEquals = {
            "ec2:AuthorizedService" = "codebuild.amazonaws.com"

            "ec2:Subnet" = [
              for id in local.runner_subnet_ids :
              "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.runner.account_id}:subnet/${id}"
            ]
          }
        }
      },
      {
        Sid    = "WriteBuildLogs"
        Effect = "Allow"

        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]

        Resource = "${aws_cloudwatch_log_group.github_runner[0].arn}:*"
      },
      {
        Sid    = "AccessGitHubConnection"
        Effect = "Allow"

        Action = [
          "codeconnections:GetConnection",
          "codeconnections:GetConnectionToken",
          "codeconnections:UseConnection"
        ]

        Resource = var.github_runner_connection_arn
      }
    ]
  })
}

resource "aws_codebuild_project" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  name        = local.runner_name
  description = "Ephemeral private GitHub Actions deployment runner"

  service_role = aws_iam_role.github_runner[0].arn

  build_timeout          = 40
  queued_timeout         = 10
  concurrent_build_limit = 1

  artifacts {
    type = "NO_ARTIFACTS"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"

    privileged_mode = false
  }

  source {
    type     = "GITHUB"
    location = var.github_runner_repository_url

    auth {
      type     = "CODECONNECTIONS"
      resource = var.github_runner_connection_arn
    }
  }

  vpc_config {
    vpc_id = local.runner_network.vpc_id

    subnets = local.runner_subnet_ids

    security_group_ids = [
      aws_security_group.github_runner[0].id
    ]
  }

  logs_config {
    cloudwatch_logs {
      status      = "ENABLED"
      group_name  = aws_cloudwatch_log_group.github_runner[0].name
      stream_name = "deployment"
    }
  }

  depends_on = [
    aws_iam_role_policy.github_runner
  ]
}

resource "aws_codebuild_webhook" "github_runner" {
  count = var.enable_github_runner ? 1 : 0

  project_name = aws_codebuild_project.github_runner[0].name

  build_type = "BUILD"

  filter_group {
    filter {
      type    = "EVENT"
      pattern = "WORKFLOW_JOB_QUEUED"
    }

    filter {
      type    = "WORKFLOW_NAME"
      pattern = "^(Build Platform Images|Deploy Platform Development)$"
    }

    filter {
      type    = "ACTOR_ACCOUNT_ID"
      pattern = "^${var.github_runner_actor_id}$"
    }
  }
}

output "github_runner_name" {
  value = try(
    aws_codebuild_project.github_runner[0].name,
    null
  )
}

output "github_runner_role_arn" {
  value = try(
    aws_iam_role.github_runner[0].arn,
    null
  )
}

output "github_runner_security_group_id" {
  value = try(
    aws_security_group.github_runner[0].id,
    null
  )
}