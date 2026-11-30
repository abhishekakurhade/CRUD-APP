############################################
# RDS MySQL setup (subnet group + security group + instance)
############################################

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
