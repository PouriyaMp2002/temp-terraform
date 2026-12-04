data "terraform_remote_state" "stack" {
  for_each = toset([
    "network",
    "security",
    "platform"
  ])

  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "${var.environment}/${each.key}/terraform.tfstate"
    region = var.aws_region
  }
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  network  = data.terraform_remote_state.stack["network"].outputs
  security = data.terraform_remote_state.stack["security"].outputs
  platform = data.terraform_remote_state.stack["platform"].outputs

  controller_version         = "3.6.3"
  controller_service_account = "aws-load-balancer-controller"

  alb_name = "${local.name_prefix}-alb"

  https_enabled = var.domain_name != ""
}