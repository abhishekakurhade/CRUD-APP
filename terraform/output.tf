output "vpc_id" {
  description = "ID of the custom VPC"
  value       = aws_vpc.custom_vpc.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the custom VPC"
  value       = aws_vpc.custom_vpc.cidr_block
}

output "availability_zones" {
  description = "Availability zones used"
  value       = aws_subnet.frontend_public_subnet[*].availability_zone
}

output "internet_gateway_id" {
  description = "ID of the internet gateway"
  value       = aws_internet_gateway.internet_gateway.id
}

output "nat_gateway_ids" {
  description = "IDs of the NAT gateways (one per AZ)"
  value       = aws_nat_gateway.nat_gateway[*].id
}

output "nat_gateway_public_ips" {
  description = "Public IPs of the NAT gateways"
  value       = aws_eip.nat_gateway_eip[*].public_ip
}

output "frontend_public_subnet_ids" {
  description = "Public subnet IDs for the frontend tier"
  value       = aws_subnet.frontend_public_subnet[*].id
}

output "backend_private_subnet_ids" {
  description = "Private subnet IDs for the backend tier"
  value       = aws_subnet.backend_private_subnet[*].id
}

output "database_private_subnet_ids" {
  description = "Private subnet IDs for the database tier"
  value       = aws_subnet.database_private_subnet[*].id
}

output "frontend_public_route_table_id" {
  description = "Route table ID for public frontend subnets"
  value       = aws_route_table.frontend_public_route_table.id
}

output "backend_private_route_table_ids" {
  description = "Route table IDs for private backend subnets"
  value       = aws_route_table.backend_private_route_table[*].id
}

output "database_private_route_table_ids" {
  description = "Route table IDs for private database subnets"
  value       = aws_route_table.database_private_route_table[*].id
}

output "database_subnet_group_name" {
  description = "DB subnet group name to use with RDS"
  value       = aws_db_subnet_group.database_subnet_group.name
}

output "frontend_security_group_id" {
  description = "Security group ID for the frontend tier"
  value       = aws_security_group.frontend_security_group.id
}

output "backend_security_group_id" {
  description = "Security group ID for the backend tier"
  value       = aws_security_group.backend_security_group.id
}

output "database_security_group_id" {
  description = "Security group ID for the database tier"
  value       = aws_security_group.database_security_group.id
}

output "database_endpoint" {
  description = "Connection endpoint of the RDS instance"
  value       = aws_db_instance.application_database.endpoint
}

output "database_address" {
  description = "Hostname of the RDS instance"
  value       = aws_db_instance.application_database.address
}

output "database_port" {
  description = "Port of the RDS instance"
  value       = aws_db_instance.application_database.port
}

output "database_name" {
  description = "Name of the initial database"
  value       = aws_db_instance.application_database.db_name
}

output "database_master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the master password"
  value       = aws_db_instance.application_database.master_user_secret[0].secret_arn
}

############################################
# EKS
############################################
output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.eks_cluster.name
}

output "eks_cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.eks_cluster.arn
}

output "eks_cluster_endpoint" {
  description = "Kubernetes API server endpoint"
  value       = aws_eks_cluster.eks_cluster.endpoint
}

output "eks_cluster_version" {
  description = "Kubernetes version of the cluster"
  value       = aws_eks_cluster.eks_cluster.version
}

output "eks_cluster_security_group_id" {
  description = "Security group created by EKS for the cluster"
  value       = aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id
}

output "eks_node_group_name" {
  description = "Name of the EKS node group"
  value       = aws_eks_node_group.eks_node_group.node_group_name
}

output "eks_node_role_arn" {
  description = "IAM role ARN used by worker nodes"
  value       = aws_iam_role.eks_node_role.arn
}

output "eks_kubeconfig_command" {
  description = "Command to configure kubectl for this cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.eks_cluster.name}"
}
