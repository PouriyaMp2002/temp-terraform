resource "aws_iam_role" "cloudwatch" {
  count = var.enable_cloudwatch ? 1 : 0

  name = "${local.name_prefix}-cloudwatch-agent-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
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
          "aws:RequestTag/kubernetes-namespace" = "amazon-cloudwatch"

          "aws:RequestTag/kubernetes-service-account" = "cloudwatch-agent"

          "aws:RequestTag/eks-cluster-arn" = (
            local.platform.cluster_arn
          )
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  count = var.enable_cloudwatch ? 1 : 0

  role = aws_iam_role.cloudwatch[0].name

  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_cloudwatch_log_group" "container_insights" {
  for_each = var.enable_cloudwatch ? toset([
    "application",
    "host"
  ]) : toset([])

  name = "/aws/otel/containerinsights/${local.cluster_name}/${each.key}"

  retention_in_days = var.log_retention_days

  tags = {
    Component = "observability"
  }
}

data "aws_eks_addon_version" "cloudwatch" {
  count = var.enable_cloudwatch ? 1 : 0

  addon_name         = "amazon-cloudwatch-observability"
  kubernetes_version = local.platform.cluster_version
  most_recent        = true
}

resource "aws_eks_addon" "cloudwatch" {
  count = var.enable_cloudwatch ? 1 : 0

  cluster_name = local.cluster_name

  addon_name = "amazon-cloudwatch-observability"

  addon_version = data.aws_eks_addon_version.cloudwatch[0].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  pod_identity_association {
    service_account = "cloudwatch-agent"
    role_arn        = aws_iam_role.cloudwatch[0].arn
  }

  configuration_values = jsonencode({
    otelContainerInsights = {
      enabled = true

      logs = {
        enabled = true
      }
    }

    manager = {
      applicationSignals = {
        autoMonitor = {
          monitorAllServices = false
        }
      }
    }
  })

  depends_on = [
    aws_iam_role_policy_attachment.cloudwatch,
    aws_cloudwatch_log_group.container_insights
  ]
}