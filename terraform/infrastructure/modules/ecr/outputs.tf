# Expose the repository name
output "repository_name" {
  description = "Name of the application ECR repository"
  value       = aws_ecr_repository.app.name
}

# Expose the repository URL
output "repository_url" {
  description = "URL of the application ECR repository"
  value       = aws_ecr_repository.app.repository_url
}

# Expose the repository ARN
output "repository_arn" {
  description = "ARN of the application ECR repository"
  value       = aws_ecr_repository.app.arn
}

output "platform_repository_url" {
  description = "Platform ECR repository URL"
  value       = aws_ecr_repository.platform.repository_url
}
