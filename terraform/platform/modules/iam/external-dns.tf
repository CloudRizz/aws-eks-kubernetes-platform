# Define restricted Route 53 permissions
data "aws_iam_policy_document" "external_dns" {
  statement {
    sid       = "DiscoverHostedZones"
    actions   = ["route53:ListHostedZones"]
    resources = ["*"]
  }

  statement {
    sid = "ReadHostedZone"

    actions = [
      "route53:ListResourceRecordSets",
      "route53:ListTagsForResources"
    ]

    resources = [local.hosted_zone_arn]
  }

  statement {
    sid       = "ManageApplicationRecords"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [local.hosted_zone_arn]

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = ["A", "AAAA", "CNAME", "TXT"]
    }

    condition {
      test     = "ForAllValues:StringLike"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = ["*.${local.domain_name}"]
    }
  }

  statement {
    sid       = "ProtectACMERecords"
    effect    = "Deny"
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [local.hosted_zone_arn]

    condition {
      test     = "ForAnyValue:StringLike"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = local.acme_record_names
    }
  }
}

# Create the ExternalDNS IAM policy
resource "aws_iam_policy" "external_dns" {
  name        = "${var.name_prefix}-external-dns"
  description = "Manage application DNS records"
  policy      = data.aws_iam_policy_document.external_dns.json
}

# Attach permissions to the ExternalDNS role
resource "aws_iam_role_policy_attachment" "external_dns" {
  role       = aws_iam_role.controllers["external-dns"].name
  policy_arn = aws_iam_policy.external_dns.arn
}
