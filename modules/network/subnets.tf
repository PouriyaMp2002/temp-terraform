resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id = aws_vpc.this.id

  availability_zone = var.availability_zones[
    each.value.az_key
  ]

  cidr_block = cidrsubnet(
    var.vpc_cidr,
    each.value.newbits,
    each.value.netnum
  )

  map_public_ip_on_launch = false

  tags = merge(
    {
      Name = "${local.name_prefix}-${each.key}"
      Tier = each.value.tier
    },
    each.value.tier == "public" ? {
      "kubernetes.io/role/elb" = "1"
      } : each.value.tier == "private" ? {
      "kubernetes.io/role/internal-elb" = "1"
    } : {}
  )

  lifecycle {
    precondition {
      condition = contains(
        data.aws_availability_zones.available.names,
        var.availability_zones[each.value.az_key]
      )

      error_message = "The selected Availability Zone is unavailable."
    }
  }
}