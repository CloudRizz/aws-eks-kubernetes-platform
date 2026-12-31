# AWS deployment region
variable "aws_region" {
  description = "AWS region used to deploy infrastructure"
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
  description = "Owner of the infrastructure resources"
  type        = string
}

# VPC networking configuration
variable "vpc_config" {
  description = "Configuration passed to the VPC module"

  type = object({
    cidr               = string
    availability_zones = list(string)
    enable_nat_gateway = bool
    single_nat_gateway = bool
  })

} # EKS cluster configuration
variable "eks_config" {
  description = "Configuration passed to the EKS module"

  type = object({
    kubernetes_version  = string
    instance_types      = list(string)
    min_size            = number
    max_size            = number
    desired_size        = number
    disk_size           = number
    public_access_cidrs = list(string)
    admin_principal_arn = string
  })
}
