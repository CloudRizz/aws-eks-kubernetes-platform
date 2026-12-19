locals {
  # Define controllers requiring AWS permissions
  controllers = {
    load-balancer = {
      namespace       = "kube-system"
      service_account = "aws-load-balancer-controller"
    }
  }
}
