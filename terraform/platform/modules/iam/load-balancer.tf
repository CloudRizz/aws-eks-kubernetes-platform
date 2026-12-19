# Create the release-specific controller IAM policy
resource "aws_iam_policy" "load_balancer" {
  name        = "${var.name_prefix}-load-balancer"
  description = "AWS Load Balancer Controller permissions"

  policy = file("${path.module}/policies/aws-load-balancer-controller.json")

  tags = {
    Name = "${var.name_prefix}-load-balancer"
  }
}

# Attach permissions to the controller IAM role
resource "aws_iam_role_policy_attachment" "load_balancer" {
  role       = aws_iam_role.controllers["load-balancer"].name
  policy_arn = aws_iam_policy.load_balancer.arn
}
