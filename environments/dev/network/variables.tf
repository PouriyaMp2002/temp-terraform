variable "aws_region" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "availability_zones" {
  description = "Availability Zones for the environment"

  type = object({
    a = string
    b = string
  })
}

variable "nat_mode" {
  description = "NAT Gateway deployment strategy"
  type        = string
}

variable "enable_s3_endpoint" {
  type = bool
}

variable "interface_endpoints" {
  type = set(string)
}

variable "flow_log_retention_days" {
  type = number
}

variable "extra_isolated_subnets" {
  description = "Additional isolated subnets"

  type = map(object({
    az_key = string
    netnum = number
  }))

  default = {}
}