resource "aws_db_subnet_group" "this" {
  name = "${local.name_prefix}-db-subnets"

  description = "Isolated subnets for PostgreSQL"

  subnet_ids = var.subnet_ids

  tags = {
    Name = "${local.name_prefix}-db-subnets"
  }
}