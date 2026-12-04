resource "aws_cloudwatch_log_group" "postgresql" {
  name = "/aws/rds/instance/${local.name_prefix}-postgres/postgresql"

  retention_in_days = var.database.log_retention_days

  tags = {
    Name = "${local.name_prefix}-postgres-logs"
  }
}