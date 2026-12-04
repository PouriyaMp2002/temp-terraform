resource "aws_db_parameter_group" "this" {
  name_prefix = "${local.name_prefix}-postgres-"

  family = "postgres${split(".", var.database.engine_version)[0]}"

  description = "PostgreSQL security and database parameters"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "immediate"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${local.name_prefix}-postgres-parameters"
  }
}