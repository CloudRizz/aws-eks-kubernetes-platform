# Retrieve the existing EKS cluster
data "aws_eks_cluster" "current" {
  name = local.cluster_name
}
