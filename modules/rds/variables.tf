variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "subnet_ids" {
  description = "Isolated database subnet IDs"
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct database subnets are required."
  }
}

variable "security_group_id" {
  description = "Database security group ID"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key for database and secret encryption"
  type        = string
}

variable "database" {
  description = "PostgreSQL database configuration"

  type = object({
    engine_version          = string
    instance_class          = string
    db_name                 = string
    master_username         = string
    allocated_storage       = number
    max_allocated_storage   = number
    multi_az                = bool
    backup_retention_period = number
    deletion_protection     = bool
    skip_final_snapshot     = bool
    log_retention_days      = number
  })

  validation {
    condition = (
      var.database.allocated_storage >= 20 &&
      var.database.max_allocated_storage >=
      var.database.allocated_storage
    )

    error_message = "Invalid RDS storage configuration."
  }
}