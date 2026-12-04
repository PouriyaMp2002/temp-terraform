data "terraform_remote_state" "stack" {
  for_each = toset([
    "network",
    "security",
    "data",
    "platform",
    "ingress"
  ])

  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "${var.environment}/${each.key}/terraform.tfstate"
    region = var.aws_region
  }
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  network  = data.terraform_remote_state.stack["network"].outputs
  security = data.terraform_remote_state.stack["security"].outputs
  database = data.terraform_remote_state.stack["data"].outputs
  platform = data.terraform_remote_state.stack["platform"].outputs
  ingress  = data.terraform_remote_state.stack["ingress"].outputs

  cluster_name = local.platform.cluster_name

  autoscaler_service_account = "cluster-autoscaler"
}