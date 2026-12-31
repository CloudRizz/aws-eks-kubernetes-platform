variable "eks_operator_principal_arn" {
  description = "IAM principal authorised for EKS administration"
  type        = string
}

locals {
  apply_project = "${var.project_name}-${var.environment}"
  apply_account = data.aws_caller_identity.current.account_id
  apply_ec2     = "arn:aws:ec2:${var.aws_region}:${local.apply_account}"
  apply_eks     = "arn:aws:eks:${var.aws_region}:${local.apply_account}"
  apply_cluster = "${local.apply_project}-eks"
  apply_logs    = "arn:aws:logs:${var.aws_region}:${local.apply_account}:log-group"
}

data "aws_iam_policy_document" "github_apply_infrastructure" {

  # Provision networking and launch templates
  statement {
    sid = "ProvisionNetworking"

    actions = [
      "ec2:CreateVpc",
      "ec2:ModifyVpcAttribute",
      "ec2:CreateSubnet",
      "ec2:ModifySubnetAttribute",
      "ec2:CreateInternetGateway",
      "ec2:AttachInternetGateway",
      "ec2:AllocateAddress",
      "ec2:CreateNatGateway",
      "ec2:CreateRouteTable",
      "ec2:CreateRoute",
      "ec2:DeleteRoute",
      "ec2:AssociateRouteTable",
      "ec2:ReplaceRouteTableAssociation",
      "ec2:CreateSecurityGroup",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:CreateNetworkAclEntry",
      "ec2:DeleteNetworkAclEntry",
      "ec2:ReplaceNetworkAclEntry",
      "ec2:CreateFlowLogs",
      "ec2:CreateLaunchTemplate",
      "ec2:CreateTags"
    ]

    resources = [
      for type in [
        "vpc",
        "subnet",
        "internet-gateway",
        "elastic-ip",
        "natgateway",
        "route-table",
        "security-group",
        "security-group-rule",
        "network-acl",
        "network-interface",
        "vpc-flow-log",
        "launch-template"
      ] : "${local.apply_ec2}:${type}/*"
    ]
  }

  # Permit managed node instance launches
  statement {
    sid       = "LaunchWorkerInstances"
    actions   = ["ec2:RunInstances"]
    resources = ["${local.apply_ec2}:instance/*"]

    condition {
      test     = "StringEquals"
      variable = "ec2:InstanceType"
      values   = ["t3.medium"]
    }
  }

  # Permit resources required during instance launches
  statement {
    actions = ["ec2:RunInstances"]

    resources = [
      "arn:aws:ec2:${var.aws_region}::image/*",
      "${local.apply_ec2}:subnet/*",
      "${local.apply_ec2}:security-group/*",
      "${local.apply_ec2}:network-interface/*",
      "${local.apply_ec2}:volume/*",
      "${local.apply_ec2}:launch-template/*"
    ]
  }

  # Permit tagging worker resources at launch
  statement {
    actions = ["ec2:CreateTags"]

    resources = [
      "${local.apply_ec2}:instance/*",
      "${local.apply_ec2}:volume/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["RunInstances"]
    }
  }

  # Supplement infrastructure discovery permissions
  statement {
    actions = [
      "ec2:DescribeNetworkAcls",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeSecurityGroupRules"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }
  }

  # Create EKS with explicit API-based access management
  statement {
    sid       = "CreateProjectCluster"
    actions   = ["eks:CreateCluster"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = [var.project_name]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Environment"
      values   = [var.environment]
    }

    condition {
      test     = "StringEquals"
      variable = "eks:authenticationMode"
      values   = ["API"]
    }

    condition {
      test     = "Bool"
      variable = "eks:bootstrapClusterCreatorAdminPermissions"
      values   = ["false"]
    }
  }

  # Provision managed nodes and Kubernetes add-ons
  statement {
    actions = [
      "eks:CreateNodegroup",
      "eks:CreateAddon",
      "eks:CreatePodIdentityAssociation"
    ]

    resources = [
      "${local.apply_eks}:cluster/${local.apply_cluster}",
      "${local.apply_eks}:podidentityassociation/${local.apply_cluster}/*"
    ]
  }

  # Restrict access entry creation to the designated operator
  statement {
    actions   = ["eks:CreateAccessEntry"]
    resources = ["${local.apply_eks}:cluster/${local.apply_cluster}"]

    condition {
      test     = "ArnEquals"
      variable = "eks:principalArn"
      values   = [var.eks_operator_principal_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "eks:accessEntryType"
      values   = ["STANDARD"]
    }
  }

  # Associate the authorised operator access policy
  statement {
    actions   = ["eks:AssociateAccessPolicy"]
    resources = ["${local.apply_eks}:access-entry/${local.apply_cluster}/*"]

    condition {
      test     = "ArnEquals"
      variable = "eks:principalArn"
      values   = [var.eks_operator_principal_arn]
    }

    condition {
      test     = "ArnEquals"
      variable = "eks:policyArn"
      values   = ["arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"]
    }

    condition {
      test     = "StringEquals"
      variable = "eks:accessScope"
      values   = ["cluster"]
    }
  }

  # Tag project EKS resources and inspect updates
  statement {
    actions = [
      "eks:TagResource",
      "eks:DescribeUpdate"
    ]

    resources = [
      "${local.apply_eks}:cluster/${local.apply_cluster}",
      "${local.apply_eks}:nodegroup/${local.apply_cluster}/*",
      "${local.apply_eks}:addon/${local.apply_cluster}/*",
      "${local.apply_eks}:access-entry/${local.apply_cluster}/*",
      "${local.apply_eks}:podidentityassociation/${local.apply_cluster}/*"
    ]
  }

  # Provision project logging
  statement {
    actions = [
      "logs:CreateLogGroup",
      "logs:PutRetentionPolicy",
      "logs:TagResource",
      "logs:TagLogGroup"
    ]

    resources = [
      "${local.apply_logs}:/aws/eks/${local.apply_cluster}/cluster",
      "${local.apply_logs}:/aws/eks/${local.apply_cluster}/cluster:*",
      "${local.apply_logs}:/aws/vpc-flow-log/${local.apply_project}-*"
    ]
  }

  # Provision project image repositories
  statement {
    actions = [
      "ecr:CreateRepository",
      "ecr:TagResource"
    ]

    resources = [
      "arn:aws:ecr:${var.aws_region}:${local.apply_account}:repository/${local.apply_project}-app",
      "arn:aws:ecr:${var.aws_region}:${local.apply_account}:repository/${local.apply_project}-platform-images"
    ]
  }
}

# Attach infrastructure provisioning permissions
resource "aws_iam_policy" "github_apply_infrastructure" {
  name   = "${local.apply_project}-github-infrastructure"
  policy = data.aws_iam_policy_document.github_apply_infrastructure.json
}

resource "aws_iam_role_policy_attachment" "github_apply_infrastructure" {
  role       = aws_iam_role.github_terraform_apply.name
  policy_arn = aws_iam_policy.github_apply_infrastructure.arn
}
