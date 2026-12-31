# Restrict authentication to the protected deployment environment
data "aws_iam_policy_document" "github_apply_trust" {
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
      values   = ["repo:CloudRizz@154384774/aws-eks-kubernetes-platform@1422312909:environment:terraform-apply"]
    }
  }
}

# Create a dedicated infrastructure deployment role
resource "aws_iam_role" "github_terraform_apply" {
  name                 = "${var.project_name}-${var.environment}-github-apply"
  assume_role_policy   = data.aws_iam_policy_document.github_apply_trust.json
  max_session_duration = 3600

  tags = {
    Name = "${var.project_name}-${var.environment}-github-apply"
  }
}