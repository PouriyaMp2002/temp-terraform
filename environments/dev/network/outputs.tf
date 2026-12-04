output "vpc_id" {
  value = module.network.vpc_id
}

output "vpc_cidr" {
  value = module.network.vpc_cidr
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.network.private_subnet_ids
}

output "database_subnet_ids" {
  value = module.network.database_subnet_ids
}

output "subnet_cidrs" {
  value = module.network.subnet_cidrs
}

output "availability_zones" {
  value = module.network.availability_zones
}

output "internet_gateway_id" {
  value = module.network.internet_gateway_id
}

output "public_route_table_id" {
  value = module.network.public_route_table_id
}

output "nat_gateway_ids" {
  value = module.network.nat_gateway_ids
}

output "nat_public_ips" {
  value = module.network.nat_public_ips
}

output "private_route_table_ids" {
  value = module.network.private_route_table_ids
}

output "s3_endpoint_id" {
  value = module.network.s3_endpoint_id
}

output "interface_endpoint_ids" {
  value = module.network.interface_endpoint_ids
}

output "flow_log_id" {
  value = module.network.flow_log_id
}

output "flow_log_group_name" {
  value = module.network.flow_log_group_name
}

output "subnets_by_az" {
  value = module.network.subnets_by_az
}
output "isolated_route_table_ids" {
  value = module.network.isolated_route_table_ids
}
