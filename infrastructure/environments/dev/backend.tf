terraform {
  backend "s3" {
    bucket       = "ecommerce-store-tfstate-824892928800-eu-north-1"
    key          = "ecommerce/dev/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
