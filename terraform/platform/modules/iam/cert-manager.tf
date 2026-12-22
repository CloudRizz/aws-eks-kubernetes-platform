# Define restricted ACME DNS validation permissions
data "aws_iam_policy_document" "cert_manager" {
  statement {
    sid     = "CheckDNSChanges"
    actions = ["route53:GetChange"]

    resources = [
      "arn:${data.aws_partition.current.partition}:route53:::change/*"
    ]
  }

  statement {
    sid       = "ReadHostedZone"
    actions   = ["route53:ListResourceRecordSets"]
    resources = [local.hosted_zone_arn]
  }

  statement {
    sid       = "ManageACMERecords"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [local.hosted_zone_arn]

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = ["TXT"]
    }

    condition {
      test     = "ForAllValues:StringLike"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = local.acme_record_names
    }
  }
}

# Create the cert-manager IAM policy
resource "aws_iam_policy" "cert_manager" {
  name        = "${var.name_prefix}-cert-manager"
  description = "Manage ACME DNS validation records"
  policy      = data.aws_iam_policy_document.cert_manager.json
}

# Attach permissions to the cert-manager role
resource "aws_iam_role_policy_attachment" "cert_manager" {
  role       = aws_iam_role.controllers["cert-manager"].name
  policy_arn = aws_iam_policy.cert_manager.arn
}
