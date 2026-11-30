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
      Action    = "sts:AssumeRole"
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
# EKS Cluster (custom VPC: public subnets for ALB, private app subnets for pods)
############################################
resource "aws_eks_cluster" "eks_cluster" {
  name     = var.eks_cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = var.eks_kubernetes_version

  vpc_config {
    subnet_ids = concat(
      aws_subnet.frontend_public_subnet[*].id,
      aws_subnet.backend_private_subnet[*].id
    )

    endpoint_private_access = true
    endpoint_public_access  = var.eks_endpoint_public_access
    public_access_cidrs     = var.eks_public_access_cidrs
  }

  # Access is granted explicitly through access entries
  # (eks_admin_principal_arns: your IAM user + your manually created Jenkins role)
  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = false
  }

  tags = {
    Name = var.eks_cluster_name
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy_attachment,
  ]
}

############################################
# Access entries - who can run kubectl (your IAM user/role, Jenkins role)
############################################
resource "aws_eks_access_entry" "admin" {
  for_each = toset(var.eks_admin_principal_arns)

  cluster_name  = aws_eks_cluster.eks_cluster.name
  principal_arn = each.value
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "admin" {
  for_each = toset(var.eks_admin_principal_arns)

  cluster_name  = aws_eks_cluster.eks_cluster.name
  principal_arn = each.value
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.admin]
}

############################################
# IAM Role - Fargate Pod Execution (replaces the EC2 worker node role)
############################################
resource "aws_iam_role" "eks_fargate_pod_role" {
  name = "${var.project_name}-${var.environment}-eks-fargate-pod-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks-fargate-pods.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-fargate-pod-role"
  }
}

# Lets Fargate pull images from ECR and write logs
resource "aws_iam_role_policy_attachment" "eks_fargate_pod_execution_policy_attachment" {
  role       = aws_iam_role.eks_fargate_pod_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSFargatePodExecutionRolePolicy"
}

############################################
# EKS Fargate Profile (private app subnets)
# kube-system is included so CoreDNS and the ALB controller can run (no EC2 nodes exist).
############################################
resource "aws_eks_fargate_profile" "eks_fargate_profile" {
  cluster_name           = aws_eks_cluster.eks_cluster.name
  fargate_profile_name   = var.eks_fargate_profile_name
  pod_execution_role_arn = aws_iam_role.eks_fargate_pod_role.arn
  subnet_ids             = aws_subnet.backend_private_subnet[*].id

  dynamic "selector" {
    for_each = toset(var.eks_fargate_namespaces)

    content {
      namespace = selector.value
    }
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-fargate-profile"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_fargate_pod_execution_policy_attachment,
    aws_route_table_association.backend_private_association,
    aws_nat_gateway.nat_gateway,
  ]
}

############################################
# CoreDNS add-on forced to run on Fargate
############################################
resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.eks_cluster.name
  addon_name   = "coredns"

  configuration_values = jsonencode({
    computeType = "Fargate"
  })

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_fargate_profile.eks_fargate_profile]
}

############################################
# OIDC provider (IAM Roles for Service Accounts)
############################################
data "tls_certificate" "eks_oidc" {
  url = aws_eks_cluster.eks_cluster.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks_oidc" {
  url             = aws_eks_cluster.eks_cluster.identity[0].oidc[0].issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks_oidc.certificates[0].sha1_fingerprint]

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-oidc"
  }
}

############################################
# IAM Role for the AWS Load Balancer Controller
############################################
data "http" "lbc_iam_policy" {
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/${var.lbc_version}/docs/install/iam_policy.json"
}

resource "aws_iam_policy" "lbc_policy" {
  name   = "${var.project_name}-${var.environment}-lbc-policy"
  policy = data.http.lbc_iam_policy.response_body
}

data "aws_iam_policy_document" "lbc_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks_oidc.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_eks_cluster.eks_cluster.identity[0].oidc[0].issuer, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:aws-load-balancer-controller"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_eks_cluster.eks_cluster.identity[0].oidc[0].issuer, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lbc_role" {
  name               = "${var.project_name}-${var.environment}-lbc-role"
  assume_role_policy = data.aws_iam_policy_document.lbc_assume_role.json

  tags = {
    Name = "${var.project_name}-${var.environment}-lbc-role"
  }
}

resource "aws_iam_role_policy_attachment" "lbc_policy_attachment" {
  role       = aws_iam_role.lbc_role.name
  policy_arn = aws_iam_policy.lbc_policy.arn
}
