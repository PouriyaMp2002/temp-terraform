# Disposable dev subnet: 10.10.48.0/24 is outside the original six
# subnets and the extra-isolated allocation range (66-255).
resource "aws_subnet" "fault" {
  count                   = local.is_dev ? 1 : 0
  vpc_id                  = local.network.vpc_id
  availability_zone       = local.network.availability_zones["a"]
  cidr_block              = local.test_cidr
  map_public_ip_on_launch = false
  tags                    = { Name = "${local.name}-fault" }
  depends_on              = [terraform_data.guard]
}

resource "aws_route_table" "fault" {
  count  = local.is_dev ? 1 : 0
  vpc_id = local.network.vpc_id
  tags   = { Name = "${local.name}-fault-rt" }
}

# Deliberately never associated with the existing S3 gateway endpoint.
resource "aws_route" "fault_nat" {
  count                  = local.is_dev && var.fault_mode != "route" ? 1 : 0
  route_table_id         = aws_route_table.fault[0].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = local.network.nat_gateway_ids["a"]
}

resource "aws_route_table_association" "fault" {
  count          = local.is_dev ? 1 : 0
  subnet_id      = aws_subnet.fault[0].id
  route_table_id = aws_route_table.fault[0].id
}

resource "aws_network_acl" "fault" {
  count  = local.is_dev ? 1 : 0
  vpc_id = local.network.vpc_id
  tags   = { Name = "${local.name}-fault-acl" }
}

# Stateless ACL: baseline allows IPv4 in both directions. The SG still
# enforces workload access. Rule 50 wins over rule 100 during the exercise.
resource "aws_network_acl_rule" "allow" {
  for_each       = local.is_dev ? toset(["in", "out"]) : toset([])
  network_acl_id = aws_network_acl.fault[0].id
  egress         = each.key == "out"
  rule_number    = 100
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 0
  to_port        = 0
}

resource "aws_network_acl_rule" "deny_http" {
  count          = local.is_dev && var.fault_mode == "nacl" ? 1 : 0
  network_acl_id = aws_network_acl.fault[0].id
  egress         = false
  rule_number    = 50
  protocol       = "tcp"
  rule_action    = "deny"
  cidr_block     = local.network.vpc_cidr
  from_port      = 8080
  to_port        = 8080
}

resource "aws_network_acl_association" "fault" {
  count          = local.is_dev ? 1 : 0
  network_acl_id = aws_network_acl.fault[0].id
  subnet_id      = aws_subnet.fault[0].id
  depends_on     = [aws_network_acl_rule.allow]
}
