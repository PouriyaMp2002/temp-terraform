output "backend_security_group_id" {
  value = module.security.backend_security_group_id
}

output "database_security_group_id" {
  value = module.security.database_security_group_id
}

output "data_kms_key_id" {
  value = module.security.data_kms_key_id
}

output "data_kms_key_arn" {
  value = module.security.data_kms_key_arn
}

output "data_kms_alias" {
  value = module.security.data_kms_alias
}

output "eks_cluster_role_arn" {
  value = module.security.eks_cluster_role_arn
}

output "eks_node_role_arn" {
  value = module.security.eks_node_role_arn
}

output "eks_cni_role_arn" {
  value = module.security.eks_cni_role_arn
}

output "ebs_csi_role_arn" {
  value = module.security.ebs_csi_role_arn
}