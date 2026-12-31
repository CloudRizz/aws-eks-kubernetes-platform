# Provision a private repository for hardened platform images
resource "aws_ecr_repository" "platform" {
  name                 = "${var.name_prefix}-platform-images"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
  }

  tags = {
    Name = "${var.name_prefix}-platform-images"
  }
}
