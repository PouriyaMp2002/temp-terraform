resource "aws_ecr_repository" "this" {
  for_each = var.repositories

  name = "${var.project_name}/${var.environment}/${each.key}"

  image_tag_mutability = "IMMUTABLE"

  force_delete = false

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = var.kms_key_arn
  }

  image_scanning_configuration {
    scan_on_push = each.value.scan_on_push
  }

  tags = {
    Name      = "${var.project_name}-${var.environment}-${each.key}"
    Component = each.key
    Purpose   = "container-registry"
  }
}