locals {
  # Use explicitly configured availability zones
  azs = var.config.availability_zones

  # Generate public subnet CIDR blocks
  public_subnets = [
    for index in range(length(local.azs)) :
    cidrsubnet(var.config.cidr, 8, index)
  ]

  # Generate private subnet CIDR blocks
  private_subnets = [
    for index in range(length(local.azs)) :
    cidrsubnet(var.config.cidr, 8, index + 10)
  ]
}
