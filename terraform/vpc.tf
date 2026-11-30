############################################
# Availability Zones
############################################
data "aws_availability_zones" "available" {
  state = "available"
}

############################################
# VPC
############################################
resource "aws_vpc" "custom_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-${var.environment}-vpc"
  }
}

############################################
# Internet Gateway
############################################
resource "aws_internet_gateway" "internet_gateway" {
  vpc_id = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-igw"
  }
}

############################################
# Subnets (2 AZs x 3 tiers)
# Subnet tags are set here only (no separate aws_ec2_tag resources)
# so the AWS Load Balancer Controller can discover them.
############################################
resource "aws_subnet" "frontend_public_subnet" {
  count = 2

  vpc_id                  = aws_vpc.custom_vpc.id
  cidr_block              = var.frontend_public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                                            = "${var.project_name}-${var.environment}-public-subnet-${data.aws_availability_zones.available.names[count.index]}"
    Tier                                            = "public"
    "kubernetes.io/cluster/${var.eks_cluster_name}" = "shared"
    "kubernetes.io/role/elb"                        = "1"
  }
}

resource "aws_subnet" "backend_private_subnet" {
  count = 2

  vpc_id            = aws_vpc.custom_vpc.id
  cidr_block        = var.backend_private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name                                            = "${var.project_name}-${var.environment}-private-app-subnet-${data.aws_availability_zones.available.names[count.index]}"
    Tier                                            = "backend"
    "kubernetes.io/cluster/${var.eks_cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"               = "1"
  }
}

resource "aws_subnet" "database_private_subnet" {
  count = 2

  vpc_id            = aws_vpc.custom_vpc.id
  cidr_block        = var.database_private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "${var.project_name}-${var.environment}-database-private-subnet-${data.aws_availability_zones.available.names[count.index]}"
    Tier = "database"
  }
}

############################################
# Elastic IP + NAT Gateway (one NAT in public subnet 1)
# Fargate pods in private subnets use it to pull images from ECR
############################################
resource "aws_eip" "nat_gateway_eip" {
  domain = "vpc"

  depends_on = [aws_internet_gateway.internet_gateway]

  tags = {
    Name = "${var.project_name}-${var.environment}-nat-eip"
  }
}

resource "aws_nat_gateway" "nat_gateway" {
  allocation_id = aws_eip.nat_gateway_eip.id
  subnet_id     = aws_subnet.frontend_public_subnet[0].id

  depends_on = [aws_internet_gateway.internet_gateway]

  tags = {
    Name = "${var.project_name}-${var.environment}-nat-gateway"
  }
}

############################################
# Route Tables
############################################

# Public -> Internet Gateway
resource "aws_route_table" "frontend_public_route_table" {
  vpc_id = aws_vpc.custom_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.internet_gateway.id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-public-rt"
  }
}

resource "aws_route_table_association" "frontend_public_association" {
  count = 2

  subnet_id      = aws_subnet.frontend_public_subnet[count.index].id
  route_table_id = aws_route_table.frontend_public_route_table.id
}

# Private app (backend) -> NAT Gateway
resource "aws_route_table" "backend_private_route_table" {
  vpc_id = aws_vpc.custom_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gateway.id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-private-app-rt"
  }
}

resource "aws_route_table_association" "backend_private_association" {
  count = 2

  subnet_id      = aws_subnet.backend_private_subnet[count.index].id
  route_table_id = aws_route_table.backend_private_route_table.id
}

# Private database -> fully isolated (local VPC traffic only, no internet route)
resource "aws_route_table" "database_private_route_table" {
  vpc_id = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-database-private-rt"
  }
}

resource "aws_route_table_association" "database_private_association" {
  count = 2

  subnet_id      = aws_subnet.database_private_subnet[count.index].id
  route_table_id = aws_route_table.database_private_route_table.id
}

############################################
# DB Subnet Group (for RDS)
############################################
resource "aws_db_subnet_group" "database_subnet_group" {
  name       = "rds-${var.project_name}-${var.environment}-database-subnet-group"
  subnet_ids = aws_subnet.database_private_subnet[*].id

  tags = {
    Name = "${var.project_name}-${var.environment}-database-subnet-group"
  }
}
