# Provision VPC and supporting networking resources
module "vpc" {
  #checkov:skip=CKV_TF_1:Exact Terraform Registry module version pinned.
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.8.0"

  name = "${var.name_prefix}-vpc"
  cidr = var.config.cidr

  # Configure availability zones and subnets
  azs             = local.azs
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets

  # Configure outbound internet connectivity
  create_igw             = true
  enable_nat_gateway     = var.config.enable_nat_gateway
  single_nat_gateway     = var.config.single_nat_gateway
  one_nat_gateway_per_az = false

  # Enable VPC DNS resolution
  enable_dns_support   = true
  enable_dns_hostnames = true

  # Prevent automatic public IP assignment
  map_public_ip_on_launch = false

  # Restrict the default security group
  manage_default_security_group  = true
  default_security_group_ingress = []
  default_security_group_egress  = []

  # Enable public load balancer subnet discovery
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  # Enable internal load balancer subnet discovery
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  # Capture rejected network traffic for security monitoring
  enable_flow_log                                 = true
  flow_log_traffic_type                           = "REJECT"
  create_flow_log_cloudwatch_log_group            = true
  create_flow_log_cloudwatch_iam_role             = false
  flow_log_cloudwatch_iam_role_arn                = var.flow_log_role_arn
  flow_log_cloudwatch_log_group_name_prefix       = "/aws/vpc-flow-log/${var.name_prefix}-"
  flow_log_cloudwatch_log_group_retention_in_days = 7
}
