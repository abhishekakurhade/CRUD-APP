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

variable "vpc_cidr" {
  description = "CIDR block for the custom VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "frontend_public_subnet_cidrs" {
  description = "CIDR blocks for public frontend subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "backend_private_subnet_cidrs" {
  description = "CIDR blocks for private backend subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "database_private_subnet_cidrs" {
  description = "CIDR blocks for private database subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

variable "enable_database_nat_access" {
  description = "Give database subnets outbound internet via NAT (e.g. for patching). Keep false for fully isolated databases."
  type        = bool
  default     = false
}

variable "backend_port" {
  description = "Port the backend application listens on"
  type        = number
  default     = 8080
}

variable "database_port" {
  description = "Port the database listens on (3306 MariaDB/MySQL, 5432 PostgreSQL)"
  type        = number
  default     = 3306
}

############################################
# RDS Database
############################################
variable "database_identifier" {
  description = "DB instance identifier"
  type        = string
  default     = "database-123"
}

variable "database_engine" {
  description = "Database engine (mariadb, mysql or postgres)"
  type        = string
  default     = "mariadb"
}

variable "database_engine_version" {
  description = "Database engine version (MariaDB 10.11 by default)"
  type        = string
  default     = "10.11"
}

variable "database_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "database_name" {
  description = "Name of the initial database to create"
  type        = string
  default     = "student-database"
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
  description = "Maximum storage in GB for autoscaling"
  type        = number
  default     = 100
}

variable "database_multi_az" {
  description = "Enable Multi-AZ standby (recommended for production)"
  type        = bool
  default     = false
}

variable "database_backup_retention_days" {
  description = "Number of days to keep automated backups"
  type        = number
  default     = 7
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
# EKS Cluster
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
  description = "CIDR blocks allowed to reach the public API endpoint (restrict to your IP in production)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "eks_node_group_name" {
  description = "Name of the EKS managed node group"
  type        = string
  default     = "cluster-nodegroup"
}

variable "eks_node_instance_types" {
  description = "Instance types for worker nodes"
  type        = list(string)
  default     = ["c7i-flex.large"]
}

variable "eks_node_ami_type" {
  description = "AMI type for worker nodes"
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "eks_node_capacity_type" {
  description = "ON_DEMAND or SPOT"
  type        = string
  default     = "ON_DEMAND"
}

variable "eks_node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 2
}

variable "eks_node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 1
}

variable "eks_node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 3
}

variable "eks_node_disk_size" {
  description = "Root disk size (GB) of each worker node"
  type        = number
  default     = 20
}
