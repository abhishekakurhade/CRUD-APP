############################################
# Frontend Security Group (public HTTP/HTTPS)
############################################
resource "aws_security_group" "frontend_security_group" {
  name        = "${var.project_name}-${var.environment}-frontend-sg"
  description = "Allow HTTP and HTTPS from the internet to the frontend tier"
  vpc_id      = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-frontend-sg"
    Tier = "frontend"
  }
}

resource "aws_vpc_security_group_ingress_rule" "frontend_allow_http" {
  security_group_id = aws_security_group.frontend_security_group.id
  description       = "HTTP from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "frontend_allow_https" {
  security_group_id = aws_security_group.frontend_security_group.id
  description       = "HTTPS from internet"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "frontend_allow_all_outbound" {
  security_group_id = aws_security_group.frontend_security_group.id
  description       = "Allow all outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

############################################
# Backend Security Group (only from frontend)
############################################
resource "aws_security_group" "backend_security_group" {
  name        = "${var.project_name}-${var.environment}-backend-sg"
  description = "Allow application traffic from the frontend tier only"
  vpc_id      = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-backend-sg"
    Tier = "backend"
  }
}

resource "aws_vpc_security_group_ingress_rule" "backend_allow_from_frontend" {
  security_group_id            = aws_security_group.backend_security_group.id
  description                  = "App port from frontend"
  referenced_security_group_id = aws_security_group.frontend_security_group.id
  from_port                    = var.backend_port
  to_port                      = var.backend_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "backend_allow_all_outbound" {
  security_group_id = aws_security_group.backend_security_group.id
  description       = "Allow all outbound (via NAT)"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

############################################
# Database Security Group (only from backend)
############################################
resource "aws_security_group" "database_security_group" {
  name        = "${var.project_name}-${var.environment}-database-sg"
  description = "Allow database traffic from the backend tier only"
  vpc_id      = aws_vpc.custom_vpc.id

  tags = {
    Name = "${var.project_name}-${var.environment}-database-sg"
    Tier = "database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_allow_from_backend" {
  security_group_id            = aws_security_group.database_security_group.id
  description                  = "Database port from backend"
  referenced_security_group_id = aws_security_group.backend_security_group.id
  from_port                    = var.database_port
  to_port                      = var.database_port
  ip_protocol                  = "tcp"
}
