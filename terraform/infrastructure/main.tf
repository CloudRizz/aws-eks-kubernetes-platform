# Retrieve the pre-provisioned flow logs role
data "aws_iam_role" "vpc_flow_logs" {
  name = "${local.name_prefix}-vpc-flow-logs"
}

# Provision the networking infrastructure
module "vpc" {
  source            = "./modules/vpc"
  name_prefix       = local.name_prefix
  config            = var.vpc_config
  flow_log_role_arn = data.aws_iam_role.vpc_flow_logs.arn
}

# Provision workload IAM roles and permissions
module "iam" {
  source      = "./modules/iam"
  name_prefix = local.name_prefix
}

# Provision the managed Kubernetes infrastructure
module "eks" {
  source           = "./modules/eks"
  name_prefix      = local.name_prefix
  vpc_id           = module.vpc.vpc_id
  subnet_ids       = module.vpc.private_subnet_ids
  config           = var.eks_config
  ebs_csi_role_arn = module.iam.ebs_csi_role_arn
}

# Provision the application container registry
module "ecr" {
  source      = "./modules/ecr"
  name_prefix = local.name_prefix
}
