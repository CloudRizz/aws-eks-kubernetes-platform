# Provision a private application image repository
resource "aws_ecr_repository" "app" {
  name                 = "${var.name_prefix}-app"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  # Scan images when pushed
  image_scanning_configuration {
    scan_on_push = true
  }

  # Encrypt container images at rest
  encryption_configuration {
    encryption_type = "KMS"
  }

  tags = {
    Name = "${var.name_prefix}-app"
  }
}
