output "backend_security_group_id" {
  description = "Security group ID for backend pods"
  value       = aws_security_group.backend.id
}

output "database_security_group_id" {
  description = "Security group ID for RDS PostgreSQL"
  value       = aws_security_group.database.id
}

output "data_kms_key_id" {
  description = "KMS key ID for application data"
  value       = aws_kms_key.data.key_id
}

output "data_kms_key_arn" {
  description = "KMS key ARN for application data"
  value       = aws_kms_key.data.arn
}

output "data_kms_alias" {
  description = "Alias of the application data KMS key"
  value       = aws_kms_alias.data.name
}

output "eks_cluster_role_arn" {
  description = "IAM role ARN for EKS control plane"
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "IAM role ARN for EKS worker nodes"
  value       = aws_iam_role.eks_node.arn
}

output "eks_cni_role_arn" {
  description = "IAM role ARN for the VPC CNI add-on"
  value       = aws_iam_role.eks_cni.arn
}

output "ebs_csi_role_arn" {
  description = "IAM role ARN for EBS CSI controller"
  value       = aws_iam_role.ebs_csi.arn

  depends_on = [
    aws_iam_role_policy_attachment.ebs_csi
  ]
}