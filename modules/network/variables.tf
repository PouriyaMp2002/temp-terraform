variable "project_name" { type = string }

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Environment must be dev or prod."
  }
}

variable "vpc_cidr" {
  description = "IPv4 /16 CIDR block of the VPC"
  type        = string

  validation {
    condition = (
      can(cidrnetmask(var.vpc_cidr)) &&
      endswith(var.vpc_cidr, "/16")
    )

    error_message = "The VPC must have a valid IPv4 /16 CIDR."
  }
}
variable "availability_zones" {
  description = "Availability Zones used by the network"

  type = object({
    a = string
    b = string
  })

  validation {
    condition = (
      var.availability_zones.a !=
      var.availability_zones.b
    )

    error_message = "Two different Availability Zones are required."
  }
}

variable "nat_mode" {
  description = "NAT Gateway deployment strategy"
  type        = string

  validation {
    condition = contains(
      ["none", "single", "per_az"],
      var.nat_mode
    )

    error_message = "NAT mode must be none, single, or per_az."
  }
}

variable "enable_s3_endpoint" {
  description = "Enable S3 Gateway Endpoint"
  type        = bool
  default     = true
}

variable "interface_endpoints" {
  description = "AWS services requiring interface endpoints"
  type        = set(string)
  default     = []
}

variable "flow_log_retention_days" {
  description = "CloudWatch retention period for VPC Flow Logs"
  type        = number
  default     = 7
}

variable "extra_isolated_subnets" {
  description = "Additional isolated /24 subnets"

  type = map(object({
    az_key = string
    netnum = number
  }))

  default = {}

  validation {
    condition = alltrue([
      for key, subnet in var.extra_isolated_subnets :
      startswith(key, "extra-") &&
      contains(["a", "b"], subnet.az_key) &&
      subnet.netnum >= 66 &&
      subnet.netnum <= 255 &&
      floor(subnet.netnum) == subnet.netnum
      ]) && length(distinct([
        for subnet in values(var.extra_isolated_subnets) :
        subnet.netnum
    ])) == length(var.extra_isolated_subnets)

    error_message = "Use unique /24 netnums from 66 to 255 and AZ a or b, with extra- prefixed keys."
  }
}