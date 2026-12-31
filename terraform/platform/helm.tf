# Deploy the AWS Load Balancer Controller
resource "helm_release" "aws_load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = "3.7.1"
  namespace  = "kube-system"

  values = [
    file("${path.module}/helm-values/aws-load-balancer-controller.yaml"),
    yamlencode({
      clusterName = data.aws_eks_cluster.current.name
      region      = var.aws_region
      vpcId       = data.aws_eks_cluster.current.vpc_config[0].vpc_id
    })
  ]

  wait    = true
  atomic  = true
  timeout = 600

  depends_on = [module.iam]
}

# Deploy the F5 NGINX Ingress Controller
resource "helm_release" "nginx_ingress" {
  name             = "nginx-ingress"
  repository       = "oci://ghcr.io/nginx/charts"
  chart            = "nginx-ingress"
  version          = "2.9.1"
  namespace        = "nginx-ingress"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/nginx-ingress.yaml"),
    yamlencode({
      controller = {
        service = {
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-name" = "${local.name_prefix}-nginx-nlb"

            "service.beta.kubernetes.io/aws-load-balancer-additional-resource-tags" = join(",", [
              for key, value in merge(local.tags, {
                ManagedBy = "AWSLoadBalancerController"
              }) : "${key}=${value}"
            ])
          }
        }
      }
    })
  ]

  skip_crds = true
  wait      = true
  atomic    = true
  timeout   = 600

  depends_on = [helm_release.aws_load_balancer_controller]
}

# Deploy ExternalDNS
resource "helm_release" "external_dns" {
  name             = "external-dns"
  repository       = "https://kubernetes-sigs.github.io/external-dns/"
  chart            = "external-dns"
  version          = "1.24.0"
  namespace        = "external-dns"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/external-dns.yaml"),
    yamlencode({
      domainFilters = [var.domain_name]
      txtOwnerId    = local.name_prefix

      extraArgs = [
        "--aws-zone-type=public",
        "--zone-id-filter=${data.aws_route53_zone.platform.zone_id}"
      ]

      env = [
        {
          name  = "AWS_REGION"
          value = var.aws_region
        }
      ]
    })
  ]

  wait    = true
  atomic  = true
  timeout = 600

  depends_on = [module.iam]
}

# Deploy cert-manager
resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "v1.21.3"
  namespace        = "cert-manager"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/cert-manager.yaml")
  ]

  wait    = true
  atomic  = true
  timeout = 600

  depends_on = [
    module.iam,
    helm_release.aws_load_balancer_controller
  ]
}

# Deploy Let's Encrypt certificate issuers
resource "helm_release" "cluster_issuers" {
  name      = "cluster-issuers"
  chart     = "${path.module}/charts/cluster-issuers"
  namespace = helm_release.cert_manager.namespace

  values = [
    yamlencode({
      email        = var.acme_email
      domainName   = var.domain_name
      hostedZoneId = data.aws_route53_zone.platform.zone_id
    })
  ]

  wait    = true
  atomic  = true
  timeout = 300

  depends_on = [helm_release.cert_manager]
}

# Deploy Argo CD
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.20.15"
  namespace        = "argocd"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/argocd.yaml"),
    file("${path.module}/helm-values/argocd-security-exceptions.yaml"),
    file("${path.module}/helm-values/argocd-network-policies.yaml")
  ]

  wait    = true
  atomic  = true
  timeout = 600
}

# Configure GitOps application deployment
resource "helm_release" "argocd_bootstrap" {
  name      = "argocd-bootstrap"
  chart     = "${path.module}/charts/argocd-bootstrap"
  namespace = helm_release.argocd.namespace

  wait    = true
  atomic  = true
  timeout = 300

  depends_on = [
    helm_release.argocd,
    helm_release.cert_manager
  ]
}