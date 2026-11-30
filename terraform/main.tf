terraform {
  required_version = ">= 1.10.0" # use_lockfile (S3 native locking) needs Terraform 1.10+

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0" # reads the EKS OIDC certificate (needed for IRSA)
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4" # downloads the AWS Load Balancer Controller IAM policy
    }
  }

  backend "s3" {
    bucket       = "myapp-dev-terraform-state-buckets" # must match bootstrap bucket name
    key          = "vpc/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true # S3 native state locking (no DynamoDB needed)
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

############################################
# RDS MySQL Database Instance (private database subnets)
############################################
resource "aws_db_instance" "application_database" {
  identifier = var.database_identifier

  engine         = var.database_engine
  engine_version = var.database_engine_version
  instance_class = var.database_instance_class

  db_name  = var.database_name
  username = var.database_master_username
  port     = var.database_port

  # Password is generated and stored in AWS Secrets Manager (not in Terraform code)
  manage_master_user_password = true

  allocated_storage     = var.database_allocated_storage
  max_allocated_storage = var.database_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.database_subnet_group.name
  vpc_security_group_ids = [aws_security_group.database_security_group.id]
  publicly_accessible    = false
  multi_az               = var.database_multi_az

  backup_retention_period = var.database_backup_retention_days
  backup_window           = "02:00-03:00"
  maintenance_window      = "sun:03:30-sun:04:30"

  auto_minor_version_upgrade = true
  deletion_protection        = var.database_deletion_protection
  skip_final_snapshot        = var.database_skip_final_snapshot
  final_snapshot_identifier  = var.database_skip_final_snapshot ? null : "final-${var.project_name}-${var.environment}-database-snapshot"

  tags = {
    Name = "${var.project_name}-${var.environment}-database"
    Tier = "database"
  }
}

############################################
# ALB Security Group (public HTTP/HTTPS)
# Attach it to the Ingress with the annotation:
#   alb.ingress.kubernetes.io/security-groups: <alb_security_group_id>
############################################
resource "aws_security_group" "alb_security_group" {
  name        = "${var.project_name}-${var.environment}-alb-sg"
  description = "Allow HTTP and HTTPS from the internet to the Application Load Balancer"
  vpc_id      = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-alb-sg"
    Tier = "public"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_allow_http" {
  security_group_id = aws_security_group.alb_security_group.id
  description       = "HTTP from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_allow_https" {
  security_group_id = aws_security_group.alb_security_group.id
  description       = "HTTPS from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_allow_all_outbound" {
  security_group_id = aws_security_group.alb_security_group.id
  description       = "Allow all outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

############################################
# Fargate pods use the EKS *cluster* security group automatically.
# Allow the ALB to reach the Java backend port on those pods.
############################################
resource "aws_vpc_security_group_ingress_rule" "pods_allow_from_alb" {
  security_group_id            = aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id
  description                  = "Backend app port from ALB"
  referenced_security_group_id = aws_security_group.alb_security_group.id
  from_port                    = var.backend_port
  to_port                      = var.backend_port
  ip_protocol                  = "tcp"
}

############################################
# Database Security Group (only from EKS pods)
############################################
resource "aws_security_group" "database_security_group" {
  name        = "${var.project_name}-${var.environment}-database-sg"
  description = "Allow database traffic from the EKS Fargate pods only"
  vpc_id      = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-database-sg"
    Tier = "database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_allow_from_pods" {
  security_group_id            = aws_security_group.database_security_group.id
  description                  = "MySQL from EKS Fargate pods (cluster security group)"
  referenced_security_group_id = aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id
  from_port                    = var.database_port
  to_port                      = var.database_port
  ip_protocol                  = "tcp"
}
