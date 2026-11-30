############################################
# React frontend: private S3 bucket
# Jenkins (or you) uploads the React build here:
#   aws s3 sync build/ s3://<frontend_bucket_name>
############################################
data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "frontend_bucket" {
  bucket        = "${var.project_name}-${var.environment}-frontend-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # dev setting: lets terraform destroy remove a non-empty bucket

  tags = {
    Name = "${var.project_name}-${var.environment}-frontend-bucket"
    Tier = "frontend"
  }
}

resource "aws_s3_bucket_public_access_block" "frontend_bucket_public_access" {
  bucket = aws_s3_bucket.frontend_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "frontend_bucket_encryption" {
  bucket = aws_s3_bucket.frontend_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
