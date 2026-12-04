resource "aws_secretsmanager_secret" "backend_database" {
  name = "${var.project_name}/${var.environment}/backend/database"

  description = "PostgreSQL credentials for the backend application"

  kms_key_id = (
    data.terraform_remote_state.security.outputs.data_kms_key_arn
  )

  recovery_window_in_days = var.environment == "prod" ? 30 : 7

  tags = {
    Name      = "${var.project_name}-${var.environment}-backend-db"
    Component = "backend"
    Purpose   = "database-credentials"
  }
}