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

# Restrict incoming traffic to ExternalDNS pods
resource "kubernetes_network_policy_v1" "external_dns" {
  metadata {
    name      = "${local.name_prefix}-external-dns"
    namespace = helm_release.external_dns.namespace
  }

  spec {
    pod_selector {
      match_labels = {
        "app.kubernetes.io/name"     = "external-dns"
        "app.kubernetes.io/instance" = "external-dns"
      }
    }

    policy_types = ["Ingress"]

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
        port     = "7979"
        protocol = "TCP"
      }
    }
  }

  depends_on = [helm_release.external_dns]
}

# Restrict incoming traffic to certificate management controllers
resource "kubernetes_network_policy_v1" "cert_manager" {
  metadata {
    name      = "${local.name_prefix}-cert-manager"
    namespace = helm_release.cert_manager.namespace
  }

  spec {
    pod_selector {
      match_labels = {
        "app.kubernetes.io/instance" = "cert-manager"
      }

      match_expressions {
        key      = "app.kubernetes.io/component"
        operator = "In"
        values   = ["controller", "cainjector"]
      }
    }

    policy_types = ["Ingress"]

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
        port     = "9402"
        protocol = "TCP"
      }
    }
  }

  depends_on = [helm_release.cert_manager]
}