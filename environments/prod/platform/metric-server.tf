data "aws_eks_addon_version" "metrics_server" {
  addon_name         = "metrics-server"
  kubernetes_version = var.cluster_version
  most_recent        = false
}

resource "aws_eks_addon" "metrics_server" {
  cluster_name = module.eks.cluster_name

  addon_name    = "metrics-server"
  addon_version = data.aws_eks_addon_version.metrics_server.version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [
    module.eks
  ]

  tags = {
    Name      = "${var.project_name}-${var.environment}-metrics-server"
    Component = "autoscaling"
  }
}