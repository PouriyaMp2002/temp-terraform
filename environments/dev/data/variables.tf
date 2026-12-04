variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "state_bucket_name" {
  type = string
}

variable "database" {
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
}

variable "object_storage" {
  description = "Application object storage configuration"

  type = object({
    noncurrent_expiration_days = number
    allowed_origins            = list(string)
  })
}

variable "repositories" {
  description = "Application container repositories"

  type = map(object({
    scan_on_push   = bool
    untagged_days  = number
    images_to_keep = number
  }))
}