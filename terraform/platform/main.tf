# Provision IAM permissions for platform controllers
module "iam" {
  source = "./modules/iam"

  name_prefix    = local.name_prefix
  cluster_name   = data.aws_eks_cluster.current.name
  cluster_arn    = data.aws_eks_cluster.current.arn
  hosted_zone_id = data.aws_route53_zone.platform.zone_id
  domain_name    = data.aws_route53_zone.platform.name
}
