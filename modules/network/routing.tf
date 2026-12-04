resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-public-rt"
    Tier = "public"
  }
}

resource "aws_route" "public_internet" {
  route_table_id = aws_route_table.public.id

  destination_cidr_block = "0.0.0.0/0"

  gateway_id = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = local.public_subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  for_each = local.private_subnets

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-${each.key}-rt"
    Tier = "private"
  }
}

resource "aws_route" "private_internet" {
  for_each = {
    for key, subnet in local.private_subnets :
    key => subnet
    if var.nat_mode != "none"
  }

  route_table_id = aws_route_table.private[each.key].id

  destination_cidr_block = "0.0.0.0/0"

  nat_gateway_id = aws_nat_gateway.this[
    var.nat_mode == "single" ? "a" : each.value.az_key
  ].id
}

resource "aws_route_table_association" "private" {
  for_each = local.private_subnets

  subnet_id = aws_subnet.this[each.key].id

  route_table_id = aws_route_table.private[each.key].id
}

resource "aws_route_table" "isolated" {
  for_each = local.database_subnets

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-${each.key}-rt"
    Tier = "isolated"
  }
}

resource "aws_route_table_association" "isolated" {
  for_each = local.database_subnets

  subnet_id = aws_subnet.this[each.key].id

  route_table_id = aws_route_table.isolated[each.key].id
}