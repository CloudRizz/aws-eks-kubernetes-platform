# Resource naming prefix inherited from the root module
variable "name_prefix" {
  description = "Naming prefix for networking resources"
  type        = string
}

# Define the networking module input contract
variable "config" {
  description = "VPC networking configuration"

  type = object({
    cidr               = string
    availability_zones = list(string)
    enable_nat_gateway = bool
    single_nat_gateway = bool
  })

  # Require two or three distinct availability zones
  validation {
    condition = (
      contains([2, 3], length(var.config.availability_zones)) &&
      length(distinct(var.config.availability_zones)) == length(var.config.availability_zones)
    )
    error_message = "The VPC must use two or three distinct availability zones."
  }

  # Require an IPv4 /16 network for subnet allocation
  validation {
    condition = (
      can(cidrnetmask(var.config.cidr)) &&
      endswith(var.config.cidr, "/16")
    )
    error_message = "The VPC CIDR must be a valid IPv4 /16 network."
  }
}

# Receive the pre-provisioned flow logs role ARN
variable "flow_log_role_arn" {
  description = "IAM role ARN used to publish VPC flow logs"
  type        = string
}
