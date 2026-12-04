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

variable "allowed_ingress_cidrs" {
  description = "IPv4 CIDRs allowed to access the ALB"
  type        = set(string)

  validation {
    condition = (
      length(var.allowed_ingress_cidrs) > 0 &&
      alltrue([
        for cidr in var.allowed_ingress_cidrs :
        can(cidrnetmask(cidr))
      ])
    )

    error_message = "Provide valid IPv4 CIDR ranges."
  }
}

variable "domain_name" {
  description = "Application hostname; empty for HTTP testing"
  type        = string
  default     = ""
}

variable "hosted_zone_id" {
  description = "Existing public Route 53 hosted zone ID"
  type        = string
  default     = ""

  validation {
    condition = (
      var.domain_name == "" ||
      var.hosted_zone_id != ""
    )

    error_message = "A hosted zone is required for a custom domain."
  }
}

variable "publish_dns" {
  description = "Create application DNS alias after ALB creation"
  type        = bool
  default     = false

  validation {
    condition = (
      !var.publish_dns || var.domain_name != ""
    )

    error_message = "DNS publication requires a domain name."
  }
}