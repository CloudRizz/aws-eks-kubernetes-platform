locals {
  # Define controllers requiring AWS permissions
  controllers = {
    load-balancer = {
      namespace       = "kube-system"
      service_account = "aws-load-balancer-controller"
    }

    external-dns = {
      namespace       = "external-dns"
      service_account = "external-dns"
    }

    cert-manager = {
      namespace       = "cert-manager"
      service_account = "cert-manager"
    }
  }

  # Normalise the DNS domain for Route 53 IAM conditions
  domain_name = lower(trimsuffix(var.domain_name, "."))

  # Construct the delegated hosted zone ARN
  hosted_zone_arn = "arn:${data.aws_partition.current.partition}:route53:::hostedzone/${var.hosted_zone_id}"

  # Identify DNS records reserved for ACME validation
  acme_record_names = [
    "_acme-challenge.${local.domain_name}",
    "_acme-challenge.*.${local.domain_name}"
  ]
}
