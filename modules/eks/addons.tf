resource "aws_eks_addon" "pod_identity" {
  cluster_name = aws_eks_cluster.this.name
  addon_name   = "eks-pod-identity-agent"

  addon_version = data.aws_eks_addon_version.this[
    "eks-pod-identity-agent"
  ].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = {
    Name = "${local.cluster_name}-pod-identity"
  }
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.this.name
  addon_name   = "vpc-cni"

  addon_version = data.aws_eks_addon_version.this[
    "vpc-cni"
  ].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  pod_identity_association {
    role_arn        = var.cni_role_arn
    service_account = "aws-node"
  }

  configuration_values = jsonencode({
    env = {
      ENABLE_POD_ENI                    = "true"
      POD_SECURITY_GROUP_ENFORCING_MODE = "standard"
    }
  })

  tags = {
    Name = "${local.cluster_name}-vpc-cni"
  }

  depends_on = [
    aws_eks_addon.pod_identity
  ]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.this.name
  addon_name   = "kube-proxy"

  addon_version = data.aws_eks_addon_version.this[
    "kube-proxy"
  ].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [
    aws_eks_node_group.general
  ]

  tags = {
    Name = "${local.cluster_name}-kube-proxy"
  }
}

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.this.name
  addon_name   = "coredns"

  addon_version = data.aws_eks_addon_version.this[
    "coredns"
  ].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  configuration_values = jsonencode({
    replicaCount = 2
  })

  depends_on = [
    aws_eks_node_group.general,
    aws_eks_addon.kube_proxy
  ]

  tags = {
    Name = "${local.cluster_name}-coredns"
  }
}


resource "aws_eks_addon" "ebs_csi" {
  cluster_name = aws_eks_cluster.this.name
  addon_name   = "aws-ebs-csi-driver"

  addon_version = data.aws_eks_addon_version.this[
    "aws-ebs-csi-driver"
  ].version

  resolve_conflicts_on_create = "NONE"
  resolve_conflicts_on_update = "OVERWRITE"

  pod_identity_association {
    role_arn        = var.ebs_csi_role_arn
    service_account = "ebs-csi-controller-sa"
  }

  depends_on = [
    aws_eks_node_group.general,
    aws_eks_addon.pod_identity,
    aws_eks_addon.coredns
  ]

  tags = {
    Name = "${local.cluster_name}-ebs-csi"
  }
}