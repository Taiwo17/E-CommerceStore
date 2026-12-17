variable "ecr_repository_arns" {
  description = "ARNs of ECR repositories GitHub Actions can push images to"
  type        = list(string)
}
