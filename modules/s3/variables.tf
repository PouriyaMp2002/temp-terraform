variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "kms_key_arn" {
  description = "KMS key used for S3 object encryption"
  type        = string
}

variable "noncurrent_expiration_days" {
  description = "Retention period for previous object versions"
  type        = number
  default     = 30
}

variable "allowed_origins" {
  description = "Approved browser origins for S3 CORS"
  type        = list(string)
  default     = []
}