variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name used as a prefix for resource names"
  type        = string
  default     = "3-tier-webapp"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

############################################
# Network
############################################
variable "vpc_cidr" {
  description = "CIDR block for the custom VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "frontend_public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per AZ): ALB and NAT Gateway"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "backend_private_subnet_cidrs" {
  description = "CIDR blocks for private app subnets (one per AZ): EKS Fargate pods"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "database_private_subnet_cidrs" {
  description = "CIDR blocks for private database subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "backend_port" {
  description = "Port the Java backend container listens on"
  type        = number
  default     = 8080
}

variable "database_port" {
  description = "Port the database listens on (3306 for MySQL)"
  type        = number
  default     = 3306
}

############################################
# RDS MySQL Database
############################################
variable "database_identifier" {
  description = "DB instance identifier"
  type        = string
  default     = "database-123"
}

variable "database_engine" {
  description = "Database engine"
  type        = string
  default     = "mysql"
}

variable "database_engine_version" {
  description = "Database engine version (MySQL 8.0 by default)"
  type        = string
  default     = "8.0"
}

variable "database_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "database_name" {
  description = "Name of the initial database to create"
  type        = string
  default     = "studentDatabase"
}

variable "database_master_username" {
  description = "Master username for the database"
  type        = string
  default     = "admin"
}

variable "database_allocated_storage" {
  description = "Initial storage in GB"
  type        = number
  default     = 20
}

variable "database_max_allocated_storage" {
  description = "Maximum storage in GB for autoscaling (0 = disabled)"
  type        = number
  default     = 0
}

variable "database_multi_az" {
  description = "Enable Multi-AZ standby (recommended for production)"
  type        = bool
  default     = false
}

variable "database_backup_retention_days" {
  description = "Number of days to keep automated backups"
  type        = number
  default     = 0
}

variable "database_deletion_protection" {
  description = "Prevent accidental deletion of the database"
  type        = bool
  default     = false
}

variable "database_skip_final_snapshot" {
  description = "Skip final snapshot on destroy (set false for production)"
  type        = bool
  default     = true
}

############################################
# EKS Cluster (Fargate)
############################################
variable "eks_cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "my-cluster"
}

variable "eks_kubernetes_version" {
  description = "Kubernetes version (null = latest version supported by EKS)"
  type        = string
  default     = null
}

variable "eks_endpoint_public_access" {
  description = "Allow the Kubernetes API endpoint to be reached from the internet"
  type        = bool
  default     = true
}

variable "eks_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public API endpoint (restrict to your IP and your Jenkins server IP in production)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "eks_admin_principal_arns" {
  description = "IAM user/role ARNs that get cluster-admin access for kubectl (your IAM user AND your manually created Jenkins role)"
  type        = list(string)
  default     = []
}

variable "eks_fargate_profile_name" {
  description = "Name of the EKS Fargate profile"
  type        = string
  default     = "fargate-profile"
}

variable "eks_fargate_namespaces" {
  description = "Kubernetes namespaces whose pods run on Fargate (kube-system is needed for CoreDNS and the ALB controller)"
  type        = list(string)
  default     = ["default", "kube-system"]
}

variable "lbc_version" {
  description = "AWS Load Balancer Controller release tag used to download its IAM policy (keep in sync with the Helm chart you install)"
  type        = string
  default     = "v2.7.2"
}

############################################
# React frontend (S3 + CloudFront)
############################################
variable "cloudfront_price_class" {
  description = "CloudFront price class (PriceClass_100, PriceClass_200 or PriceClass_All). PriceClass_200 includes India."
  type        = string
  default     = "PriceClass_200"
}
