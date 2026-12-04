resource "aws_vpc_endpoint" "s3" {
  count = var.enable_s3_endpoint ? 1 : 0

  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    for rt in aws_route_table.private : rt.id
  ]

  tags = {
    Name = "${local.name_prefix}-s3-endpoint"
  }
}

resource "aws_security_group" "endpoints" {
  count = length(var.interface_endpoints) > 0 ? 1 : 0

  name        = "${local.name_prefix}-endpoints-sg"
  description = "Security group for interface endpoints"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-endpoints-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "endpoints_https" {
  for_each = {
    for key, subnet in local.private_subnets :
    key => subnet
    if length(var.interface_endpoints) > 0
  }

  security_group_id = aws_security_group.endpoints[0].id

  cidr_ipv4   = aws_subnet.this[each.key].cidr_block
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"

  description = "HTTPS from ${each.key}"
}

resource "aws_vpc_endpoint" "interface" {
  for_each = var.interface_endpoints

  vpc_id = aws_vpc.this.id

  service_name = "com.amazonaws.${data.aws_region.current.region}.${each.key}"

  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    for key, subnet in local.private_subnets :
    aws_subnet.this[key].id
  ]

  security_group_ids = [
    aws_security_group.endpoints[0].id
  ]

  tags = {
    Name = "${local.name_prefix}-${each.key}-endpoint"
  }
}