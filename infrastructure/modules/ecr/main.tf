locals {
  repository_prefix = "${var.project_name}-${var.environment}"
}

resource "aws_ecr_repository" "main" {
  for_each = var.repository_names

  name                 = "${local.repository_prefix}/${each.value}"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name        = "${local.repository_prefix}-${each.value}"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_ecr_lifecycle_policy" "main" {
  for_each = aws_ecr_repository.main

  repository = each.value.name
  policy     = file("${path.module}/lifecycle-policy.json")
}
