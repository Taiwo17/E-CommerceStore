module "vpc" {
  source = "../../modules/vpc"

  project_name       = "ecommerce-store"
  environment        = "dev"
  vpc_cidr           = "10.0.0.0/16"
  az_count           = 2
  nat_gateway_per_az = false
}

module "eks" {
  source = "../../modules/eks"

  cluster_name       = "ecommerce-store-dev"
  cluster_version    = "1.37"
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids

  node_desired_size = 3

  cluster_endpoint_private_access = true
  cluster_endpoint_public_access  = true

  cluster_endpoint_public_access_cidrs = [local.administrator_public_ip]
}

module "ecr" {
  source = "../../modules/ecr"

  project_name = "ecommerce-store"
  environment  = "dev"

  repository_names = [
    "ecommerce-frontend",
    "ecommerce-gateway",
    "ecommerce-user-service",
    "ecommerce-product-service",
    "ecommerce-cart-service",
    "ecommerce-order-service"
  ]
}


module "github_oidc" {
  source = "../../modules/github-oidc"

  ecr_repository_arns = values(module.ecr.repository_arns)
}
