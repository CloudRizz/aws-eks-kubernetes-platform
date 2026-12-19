locals {
  # Generate consistent resource names
  name_prefix = "${var.project_name}-${var.environment}"

  # Derive the existing EKS cluster name
  cluster_name = "${local.name_prefix}-eks"

  # Define shared resource tags
  tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "Terraform"
    Component   = "platform"
  }
}
