# Expose the VPC id
output "vpc_id" {
  description = "ID of the project VPC"
  value       = module.vpc.vpc_id
}

# Expose the private subnet id
output "private_subnet_ids" {
  description = "Private subnets hosting the EKS workers"
  value       = module.vpc.private_subnet_ids
}

# Expose the EKS cluster name
output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

# Expose the Kubernetes API endpoint
output "cluster_endpoint" {
  description = "Endpoint of the Kubernetes API server"
  value       = module.eks.cluster_endpoint
}

# Expose the Kubernetes version
output "cluster_version" {
  description = "Kubernetes version of the EKS cluster"
  value       = module.eks.cluster_version
}

# Expose the worker security group
output "node_security_group_id" {
  description = "Security group ID of the EKS worker nodes"
  value       = module.eks.node_security_group_id
}

# Generate the local Kubernetes access command
output "configure_kubectl" {
  description = "Command to configure local Kubernetes access"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

# Expose the ECR repository name
output "ecr_repository_name" {
  description = "Name of the application ECR repository"
  value       = module.ecr.repository_name
}

# Expose the ECR repository URL
output "ecr_repository_url" {
  description = "URL used to publish application images"
  value       = module.ecr.repository_url
}

# Expose the ECR repository ARN
output "ecr_repository_arn" {
  description = "ARN used to scope CI/CD permissions"
  value       = module.ecr.repository_arn
}

output "platform_repository_url" {
  description = "ECR repository URL for platform component images"
  value       = module.ecr.platform_repository_url
}
