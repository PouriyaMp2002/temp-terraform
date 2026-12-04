resource "aws_iam_role" "autoscaler" {
  name = "${local.name_prefix}-cluster-autoscaler-role"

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
          "aws:RequestTag/kubernetes-namespace" = "kube-system"

          "aws:RequestTag/kubernetes-service-account" = (
            local.autoscaler_service_account
          )

          "aws:RequestTag/eks-cluster-arn" = (
            local.platform.cluster_arn
          )
        }
      }
    }]
  })
}

resource "aws_iam_policy" "autoscaler" {
  name = "${local.name_prefix}-cluster-autoscaler"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:DescribeAutoScalingInstances",
          "autoscaling:DescribeLaunchConfigurations",
          "autoscaling:DescribeScalingActivities",
          "autoscaling:DescribeTags",
          "ec2:DescribeImages",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeLaunchTemplateVersions",
          "ec2:GetInstanceTypesFromInstanceRequirements",
          "eks:DescribeNodegroup"
        ]

        Resource = "*"
      },
      {
        Effect = "Allow"

        Action = [
          "autoscaling:SetDesiredCapacity",
          "autoscaling:TerminateInstanceInAutoScalingGroup"
        ]

        Resource = "*"

        Condition = {
          StringEquals = {
            "aws:ResourceTag/k8s.io/cluster-autoscaler/enabled" = "true"

            "aws:ResourceTag/k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "autoscaler" {
  role       = aws_iam_role.autoscaler.name
  policy_arn = aws_iam_policy.autoscaler.arn
}

resource "aws_eks_pod_identity_association" "autoscaler" {
  cluster_name = local.cluster_name

  namespace       = "kube-system"
  service_account = local.autoscaler_service_account

  role_arn = aws_iam_role.autoscaler.arn

  depends_on = [
    aws_iam_role_policy_attachment.autoscaler
  ]
}

locals {
  discovery_tags = {
    "k8s.io/cluster-autoscaler/enabled"               = "true"
    "k8s.io/cluster-autoscaler/${local.cluster_name}" = "owned"
  }

  asg_tags = {
    for pair in setproduct(
      toset(local.platform.autoscaling_group_names),
      toset(keys(local.discovery_tags))
      ) : "${pair[0]}-${pair[1]}" => {
      asg_name = pair[0]
      key      = pair[1]
      value    = local.discovery_tags[pair[1]]
    }
  }
}

resource "aws_autoscaling_group_tag" "discovery" {
  for_each = var.manage_discovery_tags ? local.asg_tags : {}

  autoscaling_group_name = each.value.asg_name

  tag {
    key                 = each.value.key
    value               = each.value.value
    propagate_at_launch = false
  }
}

resource "helm_release" "autoscaler" {
  name       = "cluster-autoscaler"
  namespace  = "kube-system"
  repository = "https://kubernetes.github.io/autoscaler"

  chart   = "cluster-autoscaler"
  version = var.autoscaler_chart_version

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      fullnameOverride = "cluster-autoscaler"

      cloudProvider = "aws"
      awsRegion     = var.aws_region

      autoDiscovery = {
        clusterName = local.cluster_name
      }

      image = {
        tag = var.autoscaler_image_tag
      }

      rbac = {
        create = true

        serviceAccount = {
          create = true
          name   = local.autoscaler_service_account
        }
      }

      extraArgs = {
        expander                      = "least-waste"
        balance-similar-node-groups   = "true"
        scale-down-enabled            = "true"
        scale-down-unneeded-time      = "10m"
        scale-down-delay-after-add    = "10m"
        skip-nodes-with-local-storage = "true"
      }

      resources = {
        requests = {
          cpu    = "100m"
          memory = "300Mi"
        }

        limits = {
          cpu    = "500m"
          memory = "600Mi"
        }
      }
    })
  ]

  lifecycle {
    precondition {
      condition = startswith(
        var.autoscaler_image_tag,
        "v${local.platform.cluster_version}."
      )

      error_message = "Cluster Autoscaler must match the EKS Kubernetes minor version."
    }
  }

  depends_on = [
    aws_eks_pod_identity_association.autoscaler,
    aws_autoscaling_group_tag.discovery
  ]
}