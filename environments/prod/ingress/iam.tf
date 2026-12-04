resource "aws_iam_policy" "load_balancer_controller" {
  name = "${local.name_prefix}-load-balancer-controller"

  description = "AWS Load Balancer Controller permissions"

  policy = file(
    "${path.module}/../../../policies/aws-load-balancer-controller-v${local.controller_version}.json"
  )

  tags = {
    Component = "load-balancer-controller"
  }
}

resource "aws_iam_role" "load_balancer_controller" {
  name = "${local.name_prefix}-load-balancer-controller-role"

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
            "aws:RequestTag/kubernetes-namespace" = "kube-system"

            "aws:RequestTag/kubernetes-service-account" = (
              local.controller_service_account
            )

            "aws:RequestTag/eks-cluster-arn" = (
              local.platform.cluster_arn
            )
          }
        }
      }
    ]
  })

  tags = {
    Component = "load-balancer-controller"
  }
}

resource "aws_iam_role_policy_attachment" "load_balancer_controller" {
  role       = aws_iam_role.load_balancer_controller.name
  policy_arn = aws_iam_policy.load_balancer_controller.arn
}

resource "aws_eks_pod_identity_association" "load_balancer_controller" {
  cluster_name = local.platform.cluster_name

  namespace       = "kube-system"
  service_account = local.controller_service_account

  role_arn = aws_iam_role.load_balancer_controller.arn

  depends_on = [
    aws_iam_role_policy_attachment.load_balancer_controller
  ]

  tags = {
    Component = "load-balancer-controller"
  }
}