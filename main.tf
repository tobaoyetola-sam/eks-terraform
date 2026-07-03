provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      {
        Environment = var.environment
        Project     = var.project
        ManagedBy   = "terraform"
      },
      var.extra_tags
    )
  }
}

provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args = [
      "eks", "get-token",
      "--cluster-name", module.eks.cluster_name,
      "--region", var.aws_region,
    ]
  }
}

# ── Local values ───────────────────────────────────────────────────────────────

locals {
  name_prefix = "${var.project}-${var.environment}"
}

# ── Networking ─────────────────────────────────────────────────────────────────

module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  private_subnet_cidrs = var.private_subnet_cidrs
  public_subnet_cidrs  = var.public_subnet_cidrs
  cluster_name         = local.name_prefix
}

# ── EKS cluster ────────────────────────────────────────────────────────────────

module "eks" {
  source = "./modules/eks"

  cluster_name    = local.name_prefix
  cluster_version = var.cluster_version

  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids

  endpoint_private_access      = var.cluster_endpoint_private_access
  endpoint_public_access       = var.cluster_endpoint_public_access
  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs
}

# ── Managed node groups ────────────────────────────────────────────────────────

module "node_groups" {
  source = "./modules/node-groups"

  cluster_name       = module.eks.cluster_name
  node_role_arn      = module.eks.node_role_arn
  private_subnet_ids = module.vpc.private_subnet_ids
  node_groups        = var.node_groups

  depends_on = [module.eks]
}

# ── EKS add-ons ───────────────────────────────────────────────────────────────

module "addons" {
  source = "./modules/addons"

  cluster_name      = module.eks.cluster_name
  cluster_version   = var.cluster_version
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer_url   = module.eks.oidc_issuer_url

  depends_on = [module.node_groups]
}
