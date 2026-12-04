data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  bucket_name = "${local.name_prefix}-assets-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}

resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name

  force_destroy = false

  tags = {
    Name      = local.bucket_name
    Component = "object-storage"
    Purpose   = "application-assets"
  }
}