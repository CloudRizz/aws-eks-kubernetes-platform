# AWS deployment region
variable "aws_region" {
  description = "AWS region used by the platform"
  type        = string
}

# Project identifier
variable "project_name" {
  description = "Name of the infrastructure project"
  type        = string
}

# Deployment environment
variable "environment" {
  description = "Deployment environment identifier"
  type        = string
}

# Resource owner
variable "owner" {
  description = "Owner of the platform resources"
  type        = string
}

# Delegated application DNS zone
variable "domain_name" {
  description = "Public hosted zone used by platform controllers"
  type        = string
}

# Contact email for Let's Encrypt account registration
variable "acme_email" {
  description = "Email address for ACME account registration"
  type        = string
}
