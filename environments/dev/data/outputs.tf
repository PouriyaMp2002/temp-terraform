output "db_instance_identifier" {
  value = module.rds.db_instance_identifier
}

output "db_instance_arn" {
  value = module.rds.db_instance_arn
}

output "db_address" {
  value = module.rds.db_address
}

output "db_endpoint" {
  value = module.rds.db_endpoint
}

output "db_port" {
  value = module.rds.db_port
}

output "db_name" {
  value = module.rds.db_name
}

output "master_secret_arn" {
  value = module.rds.master_secret_arn
}

output "db_subnet_group_name" {
  value = module.rds.db_subnet_group_name
}

output "backend_database_secret_arn" {
  description = "ARN of the backend database credentials secret"
  value       = aws_secretsmanager_secret.backend_database.arn
}

output "backend_database_secret_name" {
  description = "Name of the backend database credentials secret"
  value       = aws_secretsmanager_secret.backend_database.name
}

output "backend_database_secret_policy_arn" {
  description = "IAM policy allowing backend database secret access"
  value       = aws_iam_policy.backend_database_secret_read.arn
}

output "assets_bucket_name" {
  value = module.assets.bucket_name
}

output "assets_bucket_arn" {
  value = module.assets.bucket_arn
}

output "assets_bucket_domain_name" {
  value = module.assets.bucket_regional_domain_name
}

output "backend_s3_policy_arn" {
  value = aws_iam_policy.backend_s3_access.arn
}

output "ecr_repository_names" {
  value = module.ecr.repository_names
}

output "ecr_repository_arns" {
  value = module.ecr.repository_arns
}

output "ecr_repository_urls" {
  value = module.ecr.repository_urls
}

output "cicd_ecr_policy_arn" {
  value = aws_iam_policy.cicd_ecr_access.arn
}