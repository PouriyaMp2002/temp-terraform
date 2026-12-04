resource "aws_eks_pod_identity_association" "backend" {
  cluster_name = module.eks.cluster_name

  namespace       = local.backend_namespace
  service_account = local.backend_service_account

  role_arn = aws_iam_role.backend.arn

  depends_on = [
    aws_iam_role_policy_attachment.backend_secrets,
    aws_iam_role_policy_attachment.backend_s3
  ]

  tags = {
    Component = "backend"
    Purpose   = "application-identity"
  }
}