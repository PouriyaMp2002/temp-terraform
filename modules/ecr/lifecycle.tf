resource "aws_ecr_lifecycle_policy" "this" {
  for_each = var.repositories

  repository = aws_ecr_repository.this[each.key].name

  policy = jsonencode({
    rules = [
      for rule in [
        {
          rulePriority = 1

          description = "Remove old untagged images"

          selection = {
            tagStatus   = "untagged"
            countType   = "sinceImagePushed"
            countUnit   = "days"
            countNumber = each.value.untagged_days
          }

          action = {
            type = "expire"
          }
        },
        {
          rulePriority = 2

          description = "Retain recent CI build images"

          selection = {
            tagStatus     = "tagged"
            tagPrefixList = ["sha-"]
            countType     = "imageCountMoreThan"
            countNumber   = each.value.images_to_keep
          }

          action = {
            type = "expire"
          }
        }
      ] : rule if var.environment != "prod" || rule.rulePriority == 1
    ]
  })
}