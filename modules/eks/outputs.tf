output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "cluster_arn" {
  value = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}

output "cluster_version" {
  value = aws_eks_cluster.this.version
}

output "cluster_certificate_authority_data" {
  value = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  value = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "cluster_log_group_name" {
  value = aws_cloudwatch_log_group.eks.name
}

output "admin_access_principals" {
  description = "IAM principals configured for EKS administration"

  value = [
    for entry in aws_eks_access_entry.admin :
    entry.principal_arn
  ]
}

output "addon_versions" {
  description = "Installed EKS add-on versions"

  value = {
    "vpc-cni" = aws_eks_addon.vpc_cni.addon_version

    "eks-pod-identity-agent" = (
      aws_eks_addon.pod_identity.addon_version
    )

    "coredns" = aws_eks_addon.coredns.addon_version

    "kube-proxy" = aws_eks_addon.kube_proxy.addon_version

    "aws-ebs-csi-driver" = aws_eks_addon.ebs_csi.addon_version
  }
}

output "node_group_name" {
  description = "Name of the general-purpose node group"
  value       = aws_eks_node_group.general.node_group_name
}

output "node_group_arn" {
  value = aws_eks_node_group.general.arn
}

output "launch_template_id" {
  value = aws_launch_template.general.id
}

output "launch_template_version" {
  value = aws_launch_template.general.latest_version
}

output "autoscaling_group_names" {
  value = aws_eks_node_group.general.resources[0].autoscaling_groups[*].name
}