locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

resource "aws_security_group" "backend" {
  name        = "${local.name_prefix}-backend-sg"
  description = "Security group for backend application pods"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name_prefix}-backend-sg"
    Tier = "application"
  }
}

resource "aws_security_group" "database" {
  name        = "${local.name_prefix}-database-sg"
  description = "Security group for RDS PostgreSQL"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name_prefix}-database-sg"
    Tier = "database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_backend" {
  security_group_id = aws_security_group.database.id

  referenced_security_group_id = aws_security_group.backend.id

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"

  description = "Allow PostgreSQL connections from backend pods"
}

resource "aws_vpc_security_group_egress_rule" "backend_to_database" {
  security_group_id = aws_security_group.backend.id

  referenced_security_group_id = aws_security_group.database.id

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"

  description = "Allow backend connections to PostgreSQL"
}