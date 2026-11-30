############################################
# Network
############################################
output "vpc_id" {
  description = "ID of the custom VPC"
  value       = aws_vpc.custom_vpc.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs (ALB, NAT Gateway, and where you can launch Jenkins manually)"
  value       = aws_subnet.frontend_public_subnet[*].id
}

output "backend_private_subnet_ids" {
  description = "Private app subnet IDs (EKS Fargate pods)"
  value       = aws_subnet.backend_private_subnet[*].id
}

output "database_private_subnet_ids" {
  description = "Private database subnet IDs"
  value       = aws_subnet.database_private_subnet[*].id
}

output "nat_gateway_public_ip" {
  description = "Public IP used by private subnets for outbound traffic"
  value       = aws_eip.nat_gateway_eip.public_ip
}

############################################
# Security groups
############################################
output "alb_security_group_id" {
  description = "Use in the Ingress annotation alb.ingress.kubernetes.io/security-groups"
  value       = aws_security_group.alb_security_group.id
}

output "database_security_group_id" {
  description = "Security group attached to RDS"
  value       = aws_security_group.database_security_group.id
}

############################################
# EKS
############################################
output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.eks_cluster.name
}

output "eks_cluster_endpoint" {
  description = "Kubernetes API endpoint"
  value       = aws_eks_cluster.eks_cluster.endpoint
}

output "eks_cluster_security_group_id" {
  description = "Cluster security group used by Fargate pods"
  value       = aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id
}

output "eks_oidc_provider_arn" {
  description = "OIDC provider ARN (IRSA)"
  value       = aws_iam_openid_connect_provider.eks_oidc.arn
}

output "lbc_role_arn" {
  description = "IAM role ARN to annotate on the aws-load-balancer-controller service account"
  value       = aws_iam_role.lbc_role.arn
}

output "kubeconfig_command" {
  description = "Command to configure kubectl for this cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.eks_cluster.name}"
}

############################################
# Database
############################################
output "database_endpoint" {
  description = "RDS endpoint (host:port)"
  value       = aws_db_instance.application_database.endpoint
}

output "database_address" {
  description = "RDS hostname only"
  value       = aws_db_instance.application_database.address
}

output "database_name" {
  description = "Initial database name"
  value       = aws_db_instance.application_database.db_name
}

output "database_master_secret_arn" {
  description = "Secrets Manager ARN holding the auto-generated master password"
  value       = aws_db_instance.application_database.master_user_secret[0].secret_arn
}

############################################
# Frontend
############################################
output "frontend_bucket_name" {
  description = "S3 bucket for the React build (aws s3 sync build/ s3://<bucket>)"
  value       = aws_s3_bucket.frontend_bucket.bucket
}

output "cloudfront_distribution_id" {
  description = "Distribution ID used for cache invalidation"
  value       = aws_cloudfront_distribution.frontend_distribution.id
}

output "cloudfront_domain_name" {
  description = "Public URL of the React frontend"
  value       = "https://${aws_cloudfront_distribution.frontend_distribution.domain_name}"
}

############################################
# ECR
############################################
output "ecr_repository_url" {
  description = "ECR repository URL for the Java backend image"
  value       = aws_ecr_repository.backend_repository.repository_url
}
