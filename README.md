# terraform-eks-staging

Terraform configuration for an Amazon EKS cluster in the **staging** environment.

## What this creates

- VPC with public + private subnets across 3 AZs
- NAT gateways (one per AZ for HA)
- EKS control plane with private + public endpoint
- Cluster IAM role and node IAM role
- OIDC provider for IRSA (IAM Roles for Service Accounts)
- Managed node groups (configurable via `node_groups` variable)
- EKS add-ons: CoreDNS, kube-proxy, VPC-CNI, EBS CSI driver..

## Prerequisites

- AWS CLI configured with sufficient permissions
- Terraform >= 1.6
- An S3 bucket and DynamoDB table for remote state

## Quick start

```bash
# 1. Backend.tf & S3 bucket and DynamoDB table Updated

# 2. Copy and fill in the staging values
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars

# 3. Initialise
terraform init

# 4. Plan
terraform plan -var-file=terraform.tfvars

# 5. Apply
terraform apply -var-file=terraform.tfvars

# 6. Update your kubeconfig
$(terraform output -raw kubeconfig_command)
```

## Module layout

```
modules/
  vpc/          — VPC, subnets, IGW, NAT, route tables
  eks/          — EKS cluster, IAM roles, security group, OIDC
  node-groups/  — Managed node groups (for_each map)
  addons/       — CoreDNS, kube-proxy, VPC-CNI, EBS CSI
```

## Promoting to production

1. Copy `environments/staging/` to `environments/production/`
2. Update the backend key (`staging/eks/` → `production/eks/`)
3. Set `cluster_endpoint_public_access = false`
4. Pin add-on versions explicitly in `modules/addons/main.tf`
5. Increase `min_size` / `max_size` for node groups
6. Use `ON_DEMAND` capacity for all critical workloads

## Adding IAM roles for service accounts (IRSA)

Use the `cluster_oidc_provider_arn` and `cluster_oidc_issuer_url` outputs to
create trust policies for workload IAM roles.

```hcl
data "aws_iam_policy_document" "my_sa_assume_role" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${replace(module.eks.oidc_issuer_url, "https://", "")}:sub"
      values   = ["system:serviceaccount:my-namespace:my-service-account"]
    }
  }
}
```
