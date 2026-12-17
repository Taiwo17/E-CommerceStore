
provider "aws" {
  region = "eu-north-1"

  default_tags {
    tags = {
      Project     = "ecommerce-store"
      Environment = "dev"
      ManagedBy   = "Terraform"
    }
  }
}
