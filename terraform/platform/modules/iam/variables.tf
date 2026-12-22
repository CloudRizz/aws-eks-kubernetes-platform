# Resource naming prefix
variable "name_prefix" {
  description = "Prefix used for IAM resource names"
  type        = string
}

# EKS cluster receiving Pod Identity associations
variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

# Identify the cluster allowed to assume controller roles
variable "cluster_arn" {
  description = "ARN of the EKS cluster"
  type        = string
}

# Delegated hosted zone accessible to DNS controllers
variable "hosted_zone_id" {
  description = "Route 53 hosted zone ID for application DNS"
  type        = string
}

# Allowed DNS domain
variable "domain_name" {
  description = "DNS domain accessible to platform controllers"
  type        = string
}