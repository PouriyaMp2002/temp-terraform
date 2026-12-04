resource "aws_eks_node_group" "general" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${local.name_prefix}-general"

  node_role_arn = var.node_role_arn
  subnet_ids    = var.subnet_ids

  version = var.cluster_version

  ami_type       = "AL2023_x86_64_STANDARD"
  capacity_type  = var.node_group.capacity_type
  instance_types = var.node_group.instance_types

  scaling_config {
    min_size     = var.node_group.min_size
    desired_size = var.node_group.desired_size
    max_size     = var.node_group.max_size
  }

  launch_template {
    id      = aws_launch_template.general.id
    version = tostring(aws_launch_template.general.latest_version)
  }

  update_config {
    max_unavailable = var.node_group.max_unavailable
  }

  labels = {
    environment = var.environment
    workload    = "general"
  }

  tags = {
    Name = "${local.name_prefix}-general"
  }

  depends_on = [
    aws_eks_addon.pod_identity,
    aws_eks_addon.vpc_cni
  ]

  lifecycle {
    ignore_changes = [
      scaling_config[0].desired_size
    ]
  }
}