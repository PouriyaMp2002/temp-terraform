variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "kms_key_arn" {
  description = "KMS key used to encrypt container images"
  type        = string
}

variable "repositories" {
  description = "Container repository configurations"

  type = map(object({
    scan_on_push   = bool
    untagged_days  = number
    images_to_keep = number
  }))

  validation {
    condition = alltrue([
      for repo in values(var.repositories) :
      repo.untagged_days >= 1 &&
      repo.images_to_keep >= 1
    ])

    error_message = "Image retention values must be positive."
  }
}