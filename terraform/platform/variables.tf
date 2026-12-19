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
