# Define Terraform planning permissions
data "aws_iam_policy_document" "github_plan" {
  statement {
    sid       = "ListStateBucket"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.terraform_state.arn]

    condition {
      test     = "StringEquals"
      variable = "s3:prefix"

      values = [
        "infrastructure/terraform.tfstate",
        "infrastructure/terraform.tfstate.tflock",
        "env:/"
      ]
    }
  }

  statement {
    sid       = "ReadInfrastructureState"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.terraform_state.arn}/infrastructure/terraform.tfstate"]
  }

  statement {
    sid = "ManageInfrastructureLock"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = ["${aws_s3_bucket.terraform_state.arn}/infrastructure/terraform.tfstate.tflock"]
  }

  # Discover regional infrastructure configuration
  statement {
    sid = "ReadRegionalInfrastructure"

    actions = [
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeAccountAttributes",
      "ec2:DescribeAddresses",
      "ec2:DescribeAddressesAttribute",
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeVpcs",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeSubnets",
      "ec2:DescribeRouteTables",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNatGateways",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeLaunchTemplates",
      "ec2:DescribeLaunchTemplateVersions",
      "ec2:DescribeFlowLogs",
      "ec2:DescribeNetworkAcls",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeTags",
      "eks:DescribeCluster",
      "eks:DescribeAddon",
      "eks:DescribeAddonVersions",
      "eks:DescribeNodegroup",
      "eks:DescribeAccessEntry",
      "eks:DescribePodIdentityAssociation",
      "eks:ListAssociatedAccessPolicies",
      "eks:ListTagsForResource",
      "logs:DescribeLogGroups",
      "logs:ListTagsLogGroup",
      "logs:ListTagsForResource"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = [var.aws_region]
    }
  }

  # Read project IAM roles and attached policies
  statement {
    sid = "ReadProjectRoles"

    actions = [
      "iam:GetRole",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:ListRoleTags"
    ]

    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.project_name}-${var.environment}-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/vpc-flow-log-*"
    ]
  }

  statement {
    sid = "ReadIAMPolicies"

    actions = [
      "iam:GetPolicy",
      "iam:GetPolicyVersion",
      "iam:ListPolicyVersions",
      "iam:ListPolicyTags"
    ]

    resources = [
      "arn:aws:iam::aws:policy/*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/${var.project_name}-${var.environment}-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/vpc-flow-log-*"
    ]
  }

  # Read the application and platform image repositories
  statement {
    sid = "ReadECRRepository"

    actions = [
      "ecr:DescribeRepositories",
      "ecr:ListTagsForResource"
    ]

    resources = [
      "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.project_name}-${var.environment}-app",
      "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.project_name}-${var.environment}-platform-images"
    ]
  }

  # Retrieve public EKS-optimised AMI metadata
  statement {
    sid = "ReadEKSAMIParameters"

    actions = ["ssm:GetParameter"]

    resources = [
      "arn:aws:ssm:${var.aws_region}::parameter/aws/service/eks/optimized-ami/*"
    ]
  }
}

# Attach planning permissions to the GitHub role
resource "aws_iam_role_policy" "github_plan" {
  name   = "terraform-plan"
  role   = aws_iam_role.github_terraform_plan.id
  policy = data.aws_iam_policy_document.github_plan.json
}
