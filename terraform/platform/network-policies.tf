# Restrict incoming traffic to NGINX ingress controller pods
resource "kubernetes_network_policy_v1" "nginx_ingress" {
  metadata {
    name      = "${local.name_prefix}-nginx-ingress"
    namespace = helm_release.nginx_ingress.namespace
  }

  spec {
    # Select only NGINX ingress controller pods
    pod_selector {
      match_labels = {
        "app.kubernetes.io/name"     = "nginx-ingress"
        "app.kubernetes.io/instance" = "nginx-ingress"
      }
    }

    policy_types = ["Ingress"]

    # Allow public HTTP and HTTPS traffic
    ingress {
      ports {
        port     = "80"
        protocol = "TCP"
      }

      ports {
        port     = "443"
        protocol = "TCP"
      }
    }

    # Allow metrics collection from the monitoring namespace
    ingress {
      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "monitoring"
          }
        }
      }

      ports {
        port     = "9113"
        protocol = "TCP"
      }
    }
  }

  depends_on = [helm_release.nginx_ingress]
}
