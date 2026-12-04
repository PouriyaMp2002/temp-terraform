variable "aws_region" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "state_bucket_name" {
  description = "S3 bucket containing Terraform state"
  type        = string
}