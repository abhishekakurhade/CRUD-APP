############################################
# ECR repository for the Java backend Docker image
############################################
resource "aws_ecr_repository" "backend_repository" {
  name                 = "${var.project_name}-${var.environment}-backend"
  image_tag_mutability = "MUTABLE"
  force_delete         = true # dev setting: allows destroy even when images exist

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-backend-ecr"
    Tier = "backend"
  }
}

# Keep only the latest 10 images to save storage cost
resource "aws_ecr_lifecycle_policy" "backend_repository_lifecycle" {
  repository = aws_ecr_repository.backend_repository.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep last 10 images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = {
        type = "expire"
      }
    }]
  })
}
