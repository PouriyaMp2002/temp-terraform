variable "project_name" {
  type = string
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environment must be dev or prod."
  }
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
}

variable "cluster_role_arn" {
  description = "IAM role ARN for the EKS control plane"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets used by the EKS control plane"
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct subnets are required."
  }
}

variable "endpoint_private_access" {
  type    = bool
  default = true
}

variable "endpoint_public_access" {
  type    = bool
  default = false
}

variable "public_access_cidrs" {
  description = "CIDRs authorized to access the public EKS endpoint"
  type        = list(string)
  default     = []
}

variable "service_ipv4_cidr" {
  description = "CIDR range for Kubernetes Services"
  type        = string
}

variable "log_retention_days" {
  description = "Control plane log retention"
  type        = number
  default     = 7
}

variable "admin_principal_arns" {
  description = "IAM principal ARNs with EKS administrator access"
  type        = set(string)
}

variable "cni_role_arn" {
  description = "IAM role ARN for the VPC CNI add-on"
  type        = string
}

variable "node_role_arn" {
  description = "IAM role ARN for EKS worker nodes"
  type        = string
}

variable "node_group" {
  description = "Configuration for the general-purpose node group"

  type = object({
    instance_types  = list(string)
    capacity_type   = string
    min_size        = number
    desired_size    = number
    max_size        = number
    disk_size       = number
    max_unavailable = number
  })

  validation {
    condition = contains(
      ["ON_DEMAND", "SPOT"],
      var.node_group.capacity_type
    )

    error_message = "Capacity type must be ON_DEMAND or SPOT."
  }

  validation {
    condition = (
      var.node_group.min_size >= 0 &&
      var.node_group.min_size <= var.node_group.desired_size &&
      var.node_group.desired_size <= var.node_group.max_size
    )

    error_message = "Node group scaling sizes are invalid."
  }
}

variable "ebs_csi_role_arn" {
  description = "IAM role ARN for the EBS CSI controller"
  type        = string
}