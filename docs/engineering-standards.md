
# Engineering Standards

## Code Quality
- Follow modular, DRY and KISS principles.
- Maintain separation of concerns.
- Use descriptive names and meaningful single-line comments.
- Avoid hardcoded environment-specific values.
- Remove unused code and files.

## Resource Naming and Tagging
- Naming convention: `<project>-<environment>-<resource>`.
- Generate consistent resource names using Terraform locals.
- Apply provider-level default tags and resource-specific Name tags.
- Configure tags for controller-managed AWS resources where supported.

| Tag | Value |
|---|---|
| Name | Resource-specific name |
| Project | eks-platform |
| Environment | dev |
| ManagedBy | Resource management tool |
| Owner | CloudRizz |

## Terraform
- Use reusable modules with defined inputs and outputs.
- Separate bootstrap, infrastructure and platform states.
- Use encrypted, versioned S3 remote state with native locking.
- Pin and review dependency versions.
- Validate and review plans before applying changes.

## Kubernetes and Helm
- Use dedicated namespaces and least-privilege RBAC.
- Configure appropriate resource requests, limits and health probes.
- Run containers as non-root where supported.
- Pin Helm chart versions and use immutable application image references.
- Manage application deployments declaratively.

## Security
- Use least-privilege IAM, EKS Pod Identity and GitHub OIDC.
- Keep worker nodes private and restrict Kubernetes API access.
- Never commit credentials, secrets or Terraform state.
- Integrate automated security scanning.

## Git and CI/CD
- Track tasks using GitHub Issues and Projects.
- Use feature branches, pull requests and Conventional Commits.
- Protect main and require appropriate validation checks.
- Separate infrastructure provisioning, image publication and GitOps delivery.
- Use Argo CD for application reconciliation.

## Reliability and Cost
- Deploy workloads across Availability Zones where appropriate.
- Monitor workload and infrastructure health.
- Test recovery, scaling and rollback.
- Right-size resources and document architectural trade-offs.
- Automate controlled teardown and audit remaining AWS resources.

## Documentation
- Maintain accurate architecture diagrams.
- Document engineering decisions and troubleshooting.
- Capture evidence of validated functionality.
- Clearly distinguish tested functionality from planned improvements.
