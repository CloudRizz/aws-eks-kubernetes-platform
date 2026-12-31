locals {
  apply_role_prefix = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-${var.environment}"

  apply_workload_roles = {
    cluster = {
      arn      = "${local.apply_role_prefix}-eks-cluster-*"
      policies = ["AmazonEKSClusterPolicy"]
      services = ["eks.amazonaws.com"]
    }

    nodes = {
      arn = "${local.apply_role_prefix}-node"
      policies = [
        "AmazonEKSWorkerNodePolicy",
        "AmazonEC2ContainerRegistryReadOnly",
        "AmazonEKS_CNI_Policy"
      ]
      services = ["ec2.amazonaws.com", "eks.amazonaws.com"]
    }

    ebs = {
      arn      = "${local.apply_role_prefix}-ebs-csi"
      policies = ["AmazonEBSCSIDriverPolicyV2"]
      services = ["pods.eks.amazonaws.com"]
    }
  }
}

# Reuse existing Terraform planning permissions
resource "aws_iam_role_policy" "github_apply_read" {
  name   = "terraform-read"
  role   = aws_iam_role.github_terraform_apply.id
  policy = data.aws_iam_policy_document.github_plan.json
}

data "aws_iam_policy_document" "github_apply_iam" {

  # Allow Terraform to update infrastructure state
  statement {
    sid       = "WriteInfrastructureState"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/infrastructure/terraform.tfstate"]
  }

  # Manage only the required workload roles
  statement {
    sid = "CreateWorkloadRoles"

    actions = [
      "iam:CreateRole",
      "iam:TagRole",
      "iam:UntagRole"
    ]

    resources = [
      for role in local.apply_workload_roles : role.arn
    ]
  }

  # Restrict managed policy attachments per role
  dynamic "statement" {
    for_each = local.apply_workload_roles

    content {
      actions   = ["iam:AttachRolePolicy"]
      resources = [statement.value.arn]

      condition {
        test     = "ArnEquals"
        variable = "iam:PolicyARN"

        values = [
          for policy in statement.value.policies :
          "arn:aws:iam::aws:policy/${policy}"
        ]
      }
    }
  }

  # Restrict role delegation to intended AWS services
  dynamic "statement" {
    for_each = local.apply_workload_roles

    content {
      actions   = ["iam:PassRole"]
      resources = [statement.value.arn]

      condition {
        test     = "StringEquals"
        variable = "iam:PassedToService"
        values   = statement.value.services
      }
    }
  }

  # Allow VPC Flow Logs to use the bootstrap role
  statement {
    sid       = "PassFlowLogsRole"
    actions   = ["iam:PassRole"]
    resources = [aws_iam_role.vpc_flow_logs.arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["vpc-flow-logs.amazonaws.com"]
    }
  }

  # Allow EKS to verify its node group service-linked role
  statement {
    sid     = "ReadEKSNodegroupServiceLinkedRole"
    actions = ["iam:GetRole"]

    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/eks-nodegroup.amazonaws.com/AWSServiceRoleForAmazonEKSNodegroup"
    ]
  }

  # Allow required AWS service-linked roles
  statement {
    sid     = "CreateServiceLinkedRoles"
    actions = ["iam:CreateServiceLinkedRole"]

    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"

      values = [
        "eks.amazonaws.com",
        "eks-nodegroup.amazonaws.com",
        "autoscaling.amazonaws.com"
      ]
    }
  }
}

resource "aws_iam_role_policy" "github_apply_iam" {
  name   = "terraform-iam"
  role   = aws_iam_role.github_terraform_apply.id
  policy = data.aws_iam_policy_document.github_apply_iam.json
}