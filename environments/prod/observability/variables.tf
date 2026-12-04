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

variable "autoscaler_chart_version" {
  type = string
}

variable "autoscaler_image_tag" {
  type = string
}

variable "prometheus_chart_version" {
  type = string
}

variable "manage_discovery_tags" {
  type    = bool
  default = false
}

variable "prometheus_retention" {
  type = string
}

variable "prometheus_storage_size" {
  type = string
}

variable "grafana_storage_size" {
  type = string
}

variable "log_retention_days" {
  type = number
}

variable "enable_cloudwatch" {
  type    = bool
  default = true
}

variable "alert_email" {
  type    = string
  default = ""
}

variable "rds_free_storage_threshold_gib" {
  type = number
}