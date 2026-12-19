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
