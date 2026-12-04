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
  type = string
}

variable "cluster_version" {
  type = string
}

variable "endpoint_private_access" {
  type = bool
}

variable "endpoint_public_access" {
  type = bool
}

variable "public_access_cidrs" {
  type = list(string)
}

variable "service_ipv4_cidr" {
  type = string
}

variable "log_retention_days" {
  type = number
}

variable "admin_principal_arns" {
  description = "IAM principals authorized to administer EKS"
  type        = set(string)
}

variable "node_group" {
  description = "EKS general-purpose node group configuration"

  type = object({
    instance_types  = list(string)
    capacity_type   = string
    min_size        = number
    desired_size    = number
    max_size        = number
    disk_size       = number
    max_unavailable = number
  })
}