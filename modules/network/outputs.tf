output "subnets_by_az" {
  description = "All subnets grouped by AZ"

  value = {
    for az_key, az_name in var.availability_zones :
    az_key => {
      for key, subnet in aws_subnet.this :
      key => {
        id   = subnet.id
        cidr = subnet.cidr_block
        tier = local.subnets[key].tier
      }
      if local.subnets[key].az_key == az_key
    }
  }
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs by AZ key"

  value = {
    for key, subnet in aws_subnet.this :
    local.subnets[key].az_key => subnet.id
    if local.subnets[key].tier == "public"
  }
}

output "private_subnet_ids" {
  description = "Application subnet IDs by AZ key"

  value = {
    for key, subnet in aws_subnet.this :
    local.subnets[key].az_key => subnet.id
    if local.subnets[key].tier == "private"
  }
}

output "database_subnet_ids" {
  description = "Isolated database subnet IDs by AZ key"

  value = {
    for key, subnet in aws_subnet.this :
    local.subnets[key].az_key => subnet.id
    if contains(["db-a", "db-b"], key)
  }
}

output "subnet_cidrs" {
  description = "CIDR blocks of all subnets"

  value = {
    for key, subnet in aws_subnet.this :
    key => subnet.cidr_block
  }
}

output "availability_zones" {
  description = "Availability Zones used by the VPC"
  value       = var.availability_zones
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.this.id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs by AZ key"

  value = {
    for key, nat in aws_nat_gateway.this :
    key => nat.id
  }
}

output "nat_public_ips" {
  description = "NAT Gateway public IPv4 addresses"

  value = {
    for key, eip in aws_eip.nat :
    key => eip.public_ip
  }
}

output "private_route_table_ids" {
  description = "Private route table IDs by AZ key"

  value = {
    for key, rt in aws_route_table.private :
    local.private_subnets[key].az_key => rt.id
  }
}

output "s3_endpoint_id" {
  description = "S3 Gateway Endpoint ID"
  value       = one(aws_vpc_endpoint.s3[*].id)
}

output "interface_endpoint_ids" {
  description = "Interface Endpoint IDs by service"

  value = {
    for key, endpoint in aws_vpc_endpoint.interface :
    key => endpoint.id
  }
}

output "flow_log_id" {
  description = "VPC Flow Log ID"
  value       = aws_flow_log.this.id
}

output "flow_log_group_name" {
  description = "CloudWatch Log Group for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc.name
}

output "isolated_route_table_ids" {
  description = "Isolated route table IDs by subnet key"

  value = {
    for key, rt in aws_route_table.isolated :
    key => rt.id
  }
}