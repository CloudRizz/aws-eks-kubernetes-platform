# Define pinned Kubernetes managed add-ons
locals {
  cluster_addons = {
    # Provide native AWS VPC networking
    vpc-cni = {
      before_compute = true
      addon_version  = "v1.23.3-eksbuild.2"

      # Enable Kubernetes network policy enforcement
      configuration_values = jsonencode({
        enableNetworkPolicy = "true"

        env = {
          NETWORK_POLICY_ENFORCING_MODE = "standard"
        }
      })
    }

    # Provide internal Kubernetes DNS
    coredns = {
      addon_version = "v1.14.7-eksbuild.42"
    }

    # Manage Kubernetes Service networking
    kube-proxy = {
      addon_version = "v1.36.0-eksbuild.71"
    }

    # Enable workload IAM credentials
    eks-pod-identity-agent = {
      before_compute = true
      addon_version  = "v1.4.1-eksbuild.3"
    }

    # Enable persistent EBS storage
    aws-ebs-csi-driver = {
      addon_version = "v1.69.0-eksbuild.1"

      pod_identity_association = [
        {
          role_arn        = var.ebs_csi_role_arn
          service_account = "ebs-csi-controller-sa"
        }
      ]
    }
  }
}
