module "security" {
  source = "../../../modules/security"

  project_name = var.project_name
  environment  = var.environment

  vpc_id = data.terraform_remote_state.network.outputs.vpc_id
}