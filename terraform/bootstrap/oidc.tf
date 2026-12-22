# Establish AWS trust for GitHub Actions
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  tags = {
    Name = "${var.project_name}-github-oidc"
  }
}

# Restrict GitHub authentication to the main branch
data "aws_iam_policy_document" "github_plan_trust" {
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

      values = [
        "repo:CloudRizz@154384774/aws-eks-kubernetes-platform@1422312909:ref:refs/heads/main",
        "repo:CloudRizz@154384774/aws-eks-kubernetes-platform@1422312909:environment:terraform-plan"
      ]
    }
  }
}

# Create a dedicated Terraform planning role
resource "aws_iam_role" "github_terraform_plan" {
  name               = "${var.project_name}-${var.environment}-github-plan"
  assume_role_policy = data.aws_iam_policy_document.github_plan_trust.json

  tags = {
    Name = "${var.project_name}-${var.environment}-github-plan"
  }
}
