module "eks" {
  source = "../../../modules/eks"

  project_name    = var.project_name
  environment     = var.environment
  cluster_version = var.cluster_version

  cluster_role_arn = (
    data.terraform_remote_state.security.outputs.eks_cluster_role_arn
  )

  node_role_arn = (
    data.terraform_remote_state.security.outputs.eks_node_role_arn
  )

  cni_role_arn = (
    data.terraform_remote_state.security.outputs.eks_cni_role_arn
  )

  ebs_csi_role_arn = (
    data.terraform_remote_state.security.outputs.ebs_csi_role_arn
  )

  subnet_ids = values(
    data.terraform_remote_state.network.outputs.private_subnet_ids
  )

  endpoint_private_access = var.endpoint_private_access
  endpoint_public_access  = var.endpoint_public_access
  public_access_cidrs     = var.public_access_cidrs

  service_ipv4_cidr  = var.service_ipv4_cidr
  log_retention_days = var.log_retention_days

  admin_principal_arns = var.admin_principal_arns

  node_group = var.node_group
}