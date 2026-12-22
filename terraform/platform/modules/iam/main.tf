# Retrieve the current AWS partition
data "aws_partition" "current" {}

# Define scoped Pod Identity trust policies
data "aws_iam_policy_document" "pod_identity_assume_role" {
  for_each = local.controllers

  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks-cluster-arn"
      values   = [var.cluster_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes-namespace"
      values   = [each.value.namespace]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes-service-account"
      values   = [each.value.service_account]
    }
  }
}

# Create dedicated controller IAM roles
resource "aws_iam_role" "controllers" {
  for_each = local.controllers

  name               = "${var.name_prefix}-${each.key}"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume_role[each.key].json

  tags = {
    Name = "${var.name_prefix}-${each.key}"
  }
}

# Associate Kubernetes service accounts with IAM roles
resource "aws_eks_pod_identity_association" "controllers" {
  for_each = local.controllers

  cluster_name    = var.cluster_name
  namespace       = each.value.namespace
  service_account = each.value.service_account
  role_arn        = aws_iam_role.controllers[each.key].arn
}
