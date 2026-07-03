##############################################################################
# VPC module
# Creates: VPC, public/private subnets, IGW, single NAT gateway, route tables
##############################################################################

data "aws_availability_zones" "available" {
  state = "available"
}

# ── VPC ──

resource "aws_vpc" "eks_staging" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "EKS-staging-vpc"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# ── Subnets ──

resource "aws_subnet" "private" {
  count = length(var.availability_zones)

  vpc_id            = aws_vpc.eks_staging.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "EKS-staging-private-${var.availability_zones[count.index]}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"           = "1"
  }
}

resource "aws_subnet" "public" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.eks_staging.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "EKS-staging-public-${var.availability_zones[count.index]}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                    = "1"
  }
}

# ── Internet gateway ──

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.eks_staging.id

  tags = {
    Name = "EKS-staging-igw"
  }
}

# ── Single NAT gateway (all private subnets share one) ──

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "EKS-staging-nat-eip"
  }

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id  # placed in first public subnet

  tags = {
    Name = "EKS-staging-nat"
  }

  depends_on = [aws_internet_gateway.this]
}

# ── Route tables ──

# Public route table → IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.eks_staging.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "EKS-staging-public-rt" }
}

resource "aws_route_table_association" "public" {
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Single private route table → shared NAT gateway
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.eks_staging.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = { Name = "EKS-staging-private-rt" }
}

resource "aws_route_table_association" "private" {
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
