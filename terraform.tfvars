# staging environment values
# Copy this file and fill in real values; keep out of version control

project    = "EKS"
aws_region = "eu-west-1"
environment = "staging"

cluster_version = "1.32"

# Restrict public endpoint in practice — add your CI/CD runner CIDR here
cluster_endpoint_public_access_cidrs = ["0.0.0.0/0"]

node_groups = {
  general = {
    instance_types = ["t3.medium"]
    capacity_type  = "ON_DEMAND"
    ami_type       = "AL2023_x86_64_STANDARD"
    disk_size_gb   = 50
    desired_size   = 2
    min_size       = 1
    max_size       = 4
    labels         = { role = "general" }
    taints         = []
  }

  spot = {
    instance_types = ["t3.large", "t3a.large"]
    capacity_type  = "SPOT"
    ami_type       = "AL2023_x86_64_STANDARD"
    disk_size_gb   = 50
    desired_size   = 1
    min_size       = 0
    max_size       = 6
    labels         = { role = "spot" }
    taints = [{
      key    = "spot"
      value  = "true"
      effect = "NO_SCHEDULE"
    }]
  }
}

extra_tags = {
  CostCenter = "engineering"
  Team       = "platform"
}
