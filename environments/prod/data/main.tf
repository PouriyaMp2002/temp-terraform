module "rds" {
  source = "../../../modules/rds"

  project_name = var.project_name
  environment  = var.environment

  subnet_ids = values(
    data.terraform_remote_state.network.outputs.database_subnet_ids
  )

  security_group_id = (
    data.terraform_remote_state.security.outputs.database_security_group_id
  )

  kms_key_arn = (
    data.terraform_remote_state.security.outputs.data_kms_key_arn
  )

  database = var.database
}

module "assets" {
  source = "../../../modules/s3"

  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region

  kms_key_arn = (
    data.terraform_remote_state.security.outputs.data_kms_key_arn
  )

  noncurrent_expiration_days = (
    var.object_storage.noncurrent_expiration_days
  )

  allowed_origins = var.object_storage.allowed_origins
}

module "ecr" {
  source = "../../../modules/ecr"

  project_name = var.project_name
  environment  = var.environment

  kms_key_arn = (
    data.terraform_remote_state.security.outputs.data_kms_key_arn
  )

  repositories = var.repositories
}