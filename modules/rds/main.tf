locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

resource "aws_db_instance" "this" {
  identifier = "${local.name_prefix}-postgres"

  # Database engine
  engine         = "postgres"
  engine_version = var.database.engine_version
  instance_class = var.database.instance_class

  db_name  = var.database.db_name
  username = var.database.master_username
  port     = 5432

  # Credentials
  manage_master_user_password   = true
  master_user_secret_kms_key_id = var.kms_key_arn

  # Storage
  storage_type          = "gp3"
  allocated_storage     = var.database.allocated_storage
  max_allocated_storage = var.database.max_allocated_storage

  storage_encrypted = true
  kms_key_id        = var.kms_key_arn

  # Networking
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible    = false

  # Availability
  multi_az = var.database.multi_az

  # Database configuration
  parameter_group_name = aws_db_parameter_group.this.name

  # Backup and maintenance
  backup_retention_period = var.database.backup_retention_period

  backup_window      = "03:00-03:30"
  maintenance_window = "sun:04:00-sun:05:00"

  auto_minor_version_upgrade  = true
  allow_major_version_upgrade = false
  apply_immediately           = false

  # Deletion safety
  deletion_protection = var.database.deletion_protection
  skip_final_snapshot = var.database.skip_final_snapshot

  final_snapshot_identifier = (
    var.database.skip_final_snapshot
    ? null
    : "${local.name_prefix}-postgres-final"
  )

  delete_automated_backups = var.environment == "dev"
  copy_tags_to_snapshot    = true

  # Observability
  enabled_cloudwatch_logs_exports = ["postgresql"]

  depends_on = [
    aws_cloudwatch_log_group.postgresql
  ]

  tags = {
    Name      = "${local.name_prefix}-postgres"
    Component = "database"
  }
}