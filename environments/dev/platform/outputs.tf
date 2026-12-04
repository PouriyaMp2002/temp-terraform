output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_arn" {
  value = module.eks.cluster_arn
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_version" {
  value = module.eks.cluster_version
}

output "cluster_certificate_authority_data" {
  value = module.eks.cluster_certificate_authority_data
}

output "cluster_security_group_id" {
  value = module.eks.cluster_security_group_id
}

output "cluster_log_group_name" {
  value = module.eks.cluster_log_group_name
}

output "admin_access_principals" {
  value = module.eks.admin_access_principals
}

output "addon_versions" {
  value = module.eks.addon_versions
}

output "node_group_name" {
  value = module.eks.node_group_name
}

output "node_group_arn" {
  value = module.eks.node_group_arn
}

output "launch_template_id" {
  value = module.eks.launch_template_id
}

output "launch_template_version" {
  value = module.eks.launch_template_version
}

output "autoscaling_group_names" {
  value = module.eks.autoscaling_group_names
}

output "backend_role_arn" {
  description = "Backend application IAM role ARN"
  value       = aws_iam_role.backend.arn
}

output "backend_pod_identity_association_id" {
  value = aws_eks_pod_identity_association.backend.association_id
}

output "backend_namespace" {
  value = local.backend_namespace
}

output "backend_service_account" {
  value = local.backend_service_account
}