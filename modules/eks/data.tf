data "aws_eks_addon_version" "this" {
  for_each = toset([
    "vpc-cni",
    "eks-pod-identity-agent",
    "coredns",
    "kube-proxy",
    "aws-ebs-csi-driver"
  ])

  addon_name         = each.key
  kubernetes_version = var.cluster_version
  most_recent        = false
}