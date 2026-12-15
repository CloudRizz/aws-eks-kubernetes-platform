locals {
  # Generate consistent resource names
  name_prefix       = "${var.project_name}-${var.environment}"
  state_bucket_name = "${var.project_name}-tfstate-${data.aws_caller_identity.current.account_id}"
}
