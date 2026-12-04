variable "fault_mode" {
  description = "Select one fault at a time; affects disposable test resources only."
  type        = string
  default     = "healthy"
  validation {
    condition     = contains(["healthy", "route", "sg", "nacl", "s3-policy"], var.fault_mode)
    error_message = "Choose healthy, route, sg, nacl, or s3-policy."
  }
}
