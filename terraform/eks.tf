############################################
# IAM Role - EKS Control Plane
############################################
resource "aws_iam_role" "eks_cluster_role" {
  name = "${var.project_name}-${var.environment}-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
    }]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-cluster-role"
  }
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy_attachment" {
  role       = aws_iam_role.eks_cluster_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

############################################
# EKS Cluster (uses the custom VPC, subnets and security group)
############################################
resource "aws_eks_cluster" "eks_cluster" {
  name     = var.eks_cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = var.eks_kubernetes_version

  vpc_config {
    # Public subnets (load balancers) + private backend subnets (nodes/pods)
    subnet_ids = concat(
      aws_subnet.frontend_public_subnet[*].id,
      aws_subnet.backend_private_subnet[*].id
    )

    # Extra security group attached to the control-plane network interfaces
    security_group_ids = [aws_security_group.backend_security_group.id]

    endpoint_private_access = true
    endpoint_public_access  = var.eks_endpoint_public_access
    public_access_cidrs     = var.eks_public_access_cidrs
  }

  # Cluster creator automatically gets admin access
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = {
    Name = var.eks_cluster_name
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy_attachment,
  ]
}

############################################
# Subnet tags so Kubernetes can create load balancers
############################################
resource "aws_ec2_tag" "frontend_public_subnet_cluster_tag" {
  count = 2

  resource_id = aws_subnet.frontend_public_subnet[count.index].id
  key         = "kubernetes.io/cluster/${var.eks_cluster_name}"
  value       = "shared"
}

resource "aws_ec2_tag" "frontend_public_subnet_elb_tag" {
  count = 2

  resource_id = aws_subnet.frontend_public_subnet[count.index].id
  key         = "kubernetes.io/role/elb"
  value       = "1"
}

resource "aws_ec2_tag" "backend_private_subnet_cluster_tag" {
  count = 2

  resource_id = aws_subnet.backend_private_subnet[count.index].id
  key         = "kubernetes.io/cluster/${var.eks_cluster_name}"
  value       = "shared"
}

resource "aws_ec2_tag" "backend_private_subnet_internal_elb_tag" {
  count = 2

  resource_id = aws_subnet.backend_private_subnet[count.index].id
  key         = "kubernetes.io/role/internal-elb"
  value       = "1"
}

############################################
# IAM Role - EKS Worker Nodes
############################################
resource "aws_iam_role" "eks_node_role" {
  name = "${var.project_name}-${var.environment}-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-node-role"
  }
}

resource "aws_iam_role_policy_attachment" "eks_worker_node_policy_attachment" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_ecr_read_only_policy_attachment" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "eks_cni_policy_attachment" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

############################################
# Launch Template for worker nodes
# Nodes get the EKS cluster security group (control-plane communication)
# AND the backend security group (so they can reach the RDS database).
############################################
resource "aws_launch_template" "eks_node_launch_template" {
  name_prefix = "${var.project_name}-${var.environment}-eks-node-"

  vpc_security_group_ids = [
    aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id,
    aws_security_group.backend_security_group.id
  ]

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.eks_node_disk_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # required so pods can reach instance metadata
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-${var.environment}-eks-node"
      Tier = "backend"
    }
  }
}

############################################
# EKS Managed Node Group (private backend subnets)
############################################
resource "aws_eks_node_group" "eks_node_group" {
  cluster_name    = aws_eks_cluster.eks_cluster.name
  node_group_name = var.eks_node_group_name
  node_role_arn   = aws_iam_role.eks_node_role.arn
  subnet_ids      = aws_subnet.backend_private_subnet[*].id

  instance_types = var.eks_node_instance_types
  ami_type       = var.eks_node_ami_type
  capacity_type  = var.eks_node_capacity_type

  scaling_config {
    desired_size = var.eks_node_desired_size
    min_size     = var.eks_node_min_size
    max_size     = var.eks_node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.eks_node_launch_template.id
    version = aws_launch_template.eks_node_launch_template.latest_version
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-nodegroup"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy_attachment,
    aws_iam_role_policy_attachment.eks_ecr_read_only_policy_attachment,
    aws_iam_role_policy_attachment.eks_cni_policy_attachment,
    aws_route_table_association.backend_private_association,
    aws_nat_gateway.nat_gateway,
  ]
}
