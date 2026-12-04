module "network" {
  source = "../../../modules/network"

  project_name       = var.project_name
  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones

  nat_mode = var.nat_mode

  enable_s3_endpoint      = var.enable_s3_endpoint
  interface_endpoints     = var.interface_endpoints
  flow_log_retention_days = var.flow_log_retention_days
  extra_isolated_subnets  = var.extra_isolated_subnets
}