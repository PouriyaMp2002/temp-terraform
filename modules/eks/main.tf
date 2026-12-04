locals {
  name_prefix  = "${var.project_name}-${var.environment}"
  cluster_name = "${local.name_prefix}-eks"
}

resource "aws_eks_cluster" "this" {
  name     = local.cluster_name
  version  = var.cluster_version
  role_arn = var.cluster_role_arn

  bootstrap_self_managed_addons = false

  vpc_config {
    subnet_ids = var.subnet_ids

    endpoint_private_access = var.endpoint_private_access
    endpoint_public_access  = var.endpoint_public_access

    public_access_cidrs = (
      var.endpoint_public_access
      ? var.public_access_cidrs
      : null
    )
  }

  access_config {
    authentication_mode = "API"

    bootstrap_cluster_creator_admin_permissions = false
  }

  kubernetes_network_config {
    ip_family         = "ipv4"
    service_ipv4_cidr = var.service_ipv4_cidr
  }

  upgrade_policy {
    support_type = "STANDARD"
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  lifecycle {
    precondition {
      condition = (
        var.endpoint_private_access ||
        var.endpoint_public_access
      )

      error_message = "At least one EKS endpoint must be enabled."
    }

    precondition {
      condition = (
        !var.endpoint_public_access ||
        (
          length(var.public_access_cidrs) > 0 &&
          !contains(var.public_access_cidrs, "0.0.0.0/0")
        )
      )

      error_message = "Public endpoint access requires restricted CIDRs."
    }
  }

  tags = {
    Name = local.cluster_name
  }

  depends_on = [
    aws_cloudwatch_log_group.eks
  ]
}