variable "project_name" {
  description = "Name used to identify the project."
  type        = string
  default     = "ecommerce-store"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers and hyphens."
  }
}

variable "aws_region" {
  description = "AWS region for the Terraform state bucket"
  type        = string
  default     = "eu-north-1"
}
