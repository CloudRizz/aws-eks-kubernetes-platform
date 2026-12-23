# Restrict authentication to the protected publishing environment
data "aws_iam_policy_document" "github_ecr_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:CloudRizz@154384774/aws-eks-kubernetes-platform@1422312909:environment:ecr-publish"]
    }
  }
}

# Create a dedicated ECR publishing role
resource "aws_iam_role" "github_ecr_publish" {
  name               = "${local.name_prefix}-github-ecr-publish"
  assume_role_policy = data.aws_iam_policy_document.github_ecr_trust.json

  tags = {
    Name = "${local.name_prefix}-github-ecr-publish"
  }
}

# Define restricted image publishing permissions
data "aws_iam_policy_document" "github_ecr_publish" {
  statement {
    sid       = "AuthenticateToECR"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PublishApplicationImages"
    effect = "Allow"

    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:DescribeImages"
    ]

    resources = [
      "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${local.name_prefix}-app"
    ]
  }
}

# Attach publishing permissions to the dedicated role
resource "aws_iam_role_policy" "github_ecr_publish" {
  name   = "ecr-publish"
  role   = aws_iam_role.github_ecr_publish.id
  policy = data.aws_iam_policy_document.github_ecr_publish.json
}