# Security Review

Security controls, scan results, engineering decisions and validation
evidence for the AWS EKS platform.

## EKS-04: AWS Infrastructure

### Security Controls

- Private worker nodes and restricted EKS API access.
- Encrypted gp3 volumes and IMDSv2 enforcement.
- KMS-encrypted ECR with immutable tags and image scanning.
- EKS Pod Identity with scoped IAM permissions.
- VPC Flow Logs and EKS control plane logging.
- Pinned Terraform modules and EKS add-ons.

### Checkov Results

| Scan | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Initial source | 22 | 4 | 0 |
| Initial plan | 119 | 9 | 0 |
| Final plan | 133 | 11 | 0 |

### Findings and Decisions

| Check | Justification |
|---|---|
| CKV_TF_1 | Exact Terraform Registry module versions pinned. |
| CKV_AWS_158 | Default CloudWatch encryption retained. |
| CKV_AWS_338 | Seven-day log retention for disposable infrastructure. |
| CKV_AWS_58 | Default EKS envelope encryption retained. |
| CKV_AWS_339 | EKS 1.36 standard support verified. |
| CKV_AWS_39 | Public API restricted to an approved IPv4 /32 CIDR. |
| CKV2_AWS_5 | Security group associations verified. |
| CKV2_AWS_11 | VPC Flow Logs and delivery verified. |
| CKV2_AWS_19 | NAT Gateway Elastic IP association verified. |

A single NAT Gateway, seven-day log retention and rejected-traffic
flow logs balance security, observability and cost.

These decisions require review before production use.

## EKS-05: Platform Controllers

### Security Controls

- Pinned Helm charts and immutable image digests.
- Non-root execution and read-only root filesystems.
- RuntimeDefault seccomp and restricted capabilities.
- Dedicated IAM roles through EKS Pod Identity.
- VPC CNI network policy enforcement.
- NGINX ingress NetworkPolicy.

### Checkov Results

| Component | Initial Passed | Initial Failed | Final Passed | Final Failed |
|---|---:|---:|---:|---:|
| AWS LBC | 107 | 8 | 113 | 2 |
| NGINX | 108 | 8 | 111 | 5 |
| Total | 215 | 16 | 224 | 7 |

Failed checks reduced by 56.25% without suppressing manifest findings.

### Remaining Findings

| Component | Check | Justification |
|---|---|---|
| AWS LBC | CKV_K8S_38 | Kubernetes API access required. |
| AWS LBC | CKV2_K8S_6 | NetworkPolicy deferred due to webhook and port compatibility. |
| NGINX | CKV_K8S_25 | NET_BIND_SERVICE required. |
| NGINX | CKV_K8S_38 | Kubernetes API access required. |
| NGINX | CKV_K8S_40 | Vendor-compatible non-root UID retained. |
| NGINX | CKV_K8S_8 | Native liveness probe unavailable. |
| NGINX | CKV2_K8S_6 | NetworkPolicy managed separately through Terraform. |

### Network Policy

| Traffic | Port | Access |
|---|---:|---|
| HTTP | 80 | Allowed |
| HTTPS | 443 | Allowed |
| Metrics | 9113 | Monitoring namespace only |
| Other ingress | Other | Denied |
| Egress | All | Unrestricted |

### Validation

- Provisioned 60 infrastructure and seven platform resources.
- Verified two healthy worker nodes and two replicas of each controller.
- Confirmed active NLB with healthy targets.
- Validated HTTP connectivity and NGINX NetworkPolicy enforcement.

| Test | Result |
|---|---|
| HTTP through NLB | Passed |
| Same-node HTTP to NGINX pods | Passed |
| Readiness endpoint from test pods | Blocked |
| Cross-node direct HTTP | Blocked by worker security group |

## EKS-06: DNS and TLS

### Security Controls

- Pinned ExternalDNS and cert-manager charts and image digests.
- Dedicated Pod Identity roles and scoped Route 53 permissions.
- Separate application DNS and ACME challenge permissions.
- Staging and production Let's Encrypt ClusterIssuers.
- Ingress NetworkPolicies for selected controllers.

### Checkov Results

| Component | Initial Passed | Initial Failed | Final Passed | Final Failed |
|---|---:|---:|---:|---:|
| ExternalDNS | 99 | 4 | 101 | 2 |
| cert-manager | 510 | 24 | 518 | 16 |
| Total | 609 | 28 | 619 | 18 |

Failed checks reduced by 35.71% without suppressing findings.
Platform Terraform source scan passed 58 checks with zero failures.

### Remaining Findings

| Check | Justification |
|---|---|
| CKV_K8S_38 | Kubernetes API access required. |
| CKV_K8S_40 | Vendor-compatible non-root UIDs retained. |
| CKV_K8S_8 | Native cainjector liveness probe unavailable. |
| CKV_K8S_9 | Native readiness probes unavailable for selected components. |
| CKV_K8S_155 | CA injector requires admission webhook permissions. |
| CKV2_K8S_6 | Selected NetworkPolicies managed through Terraform. |

### Network Policies

| Component | Port | Access |
|---|---:|---|
| ExternalDNS | 7979 | Monitoring namespace only |
| cert-manager | 9402 | Monitoring namespace only |
| cainjector | 9402 | Monitoring namespace only |

Egress remains unrestricted. The webhook and startup API check Job
are excluded to maintain installation and admission availability.

### Validation

- Provisioned 60 infrastructure and 20 platform resources.
- Deployed a hardened application by image digest.
- Verified automated Route 53 A and TXT record creation.
- Validated staging and production DNS-01 certificate issuance.
- Confirmed public DNS resolution and trusted HTTPS with HTTP 200.
- Verified automated DNS cleanup during teardown.

Certificate renewal and the new NetworkPolicies were not
independently tested.

## EKS-07: Terraform CI/CD

### Security Controls

- GitHub OIDC without stored AWS access keys.
- Dedicated planning role with scoped IAM permissions.
- Automated formatting, validation and Checkov scanning.
- Resource-specific baseline for seven existing bootstrap findings.
- Protected main branch with mandatory CI checks.
- Environment-scoped secrets and OIDC trust.
- Manual deployment approval restricted to main.

### Validation

| Test | Result |
|---|---|
| Invalid Terraform configuration | Rejected |
| Terraform infrastructure plan | Passed |
| Deployment approval gate | Passed |
| Gitleaks historical scan | Zero findings across 16 commits |
| Zizmor auditor | Zero findings |

Terraform apply and destroy remain manual for cost control.
The deployment approval test does not provision AWS resources.

## EKS-08: Container Security and CI/CD

### Security Controls

- Digest-pinned NGINX base image and non-root execution.
- Patched and version-pinned Alpine packages.
- SHA-pinned GitHub Actions.
- Gitleaks, Zizmor and Trivy security gates.
- Dedicated OIDC-based ECR publishing role.
- Protected publishing environment with manual approval.
- Image ID and SHA-256 artifact integrity verification.
- Immutable ECR tags and digest-based deployments.
- Automated GitOps pull requests with mandatory CI checks.

### Validation

| Test | Result |
|---|---|
| Gitleaks | Passed |
| Zizmor auditor | Zero findings |
| Trivy HIGH/CRITICAL | Zero vulnerabilities after remediation |
| Docker build | Passed |
| Non-root execution | Passed |
| HTTP smoke test | Passed |
| Artifact integrity | Passed |
| Publishing approval | Passed |
| ECR image publishing | Passed |
| Kustomize rendering | Passed |
| Automated GitOps pull request | Passed |

### GitOps

- Created hardened Kubernetes Deployment and Service manifests.
- Implemented reusable Kustomize base and development overlay.
- Published two validated images to ECR.
- Generated and merged automated pull request #27.
- Verified that only the deployment image digest changed.
- Confirmed all four mandatory checks passed.

Publishing and GitOps updates run only through manual dispatch on
main, preventing recursive publishing after a GitOps merge.

Repository-level Actions permissions allow pull request creation and
approval. The implemented workflow creates pull requests only,
without automatically approving or merging them.

Live deployment, reconciliation and rollback are deferred to EKS-09.

### Evidence

- [Container pipeline](screenshots/08-container-pipeline/02-successful-container-pipeline.png)
- [Published ECR image](screenshots/08-container-pipeline/03-ecr-published-image.png)
- [GitOps pipeline](screenshots/08-container-pipeline/04-gitops-pipeline-success.png)
- [Automated pull request](screenshots/08-container-pipeline/05-automated-gitops-pull-request-summary.png)
- [Image digest update](screenshots/08-container-pipeline/05-automated-gitops-pull-request.png)

## Troubleshooting

| Issue | Resolution |
|---|---|
| Non-root container startup failure | Configured the correct non-root UID. |
| Cross-node HTTP timeout | Identified worker security group restrictions. |
| Admission webhook unavailable | Added explicit Terraform dependencies. |
| ACME registration rejected | Corrected the registration email. |
| Browser NXDOMAIN | Resolved client-side DNS issue. |
| ECR deletion failed | Removed untagged manifests by digest. |
| Vulnerable BusyBox packages | Upgraded and pinned patched versions. |
| Container smoke test failed | Added bounded retries and diagnostic logging. |
| Zizmor workflow findings | Restricted permissions, secrets and OIDC trust. |

## EKS-09: Argo CD Security

Initial Checkov findings were reduced from 69 to 14 (79.7%).

| Check | Findings | Exception justification |
|---|---:|---|
| CKV_K8S_40 | 6 | Vendor UID 999 retained with non-root enforcement. |
| CKV_K8S_35 | 4 | Redis authentication uses Kubernetes Secret references. |
| CKV_K8S_38 | 3 | Service account tokens required for Kubernetes API operations. |
| CKV_K8S_8 | 1 | Upstream intentionally disables controller liveness checks to avoid unnecessary restarts. |

Additional controls:

- Digest-pinned container images.
- Namespace-scoped workload RBAC.
- Restricted AppProject configuration.
- Default-deny ingress network policies.
- Disabled anonymous access and container exec.
- Internal-only Argo CD service.

No Checkov findings were suppressed. Residual risks and runtime
behaviour remain subject to deployment validation.

## Teardown and Cost Management

- Removed application Ingress while ExternalDNS was running.
- Removed NGINX LoadBalancer Service before platform destruction.
- Destroyed all 80 infrastructure and platform resources after EKS-06.
- Verified empty Terraform states and successful DNS cleanup.
- Confirmed existing portfolio infrastructure remained operational.

### Cleanup Audit

All 13 resource checks passed, covering EKS, EC2, VPC, NAT Gateways,
load balancers, target groups, Elastic IPs, EBS volumes, snapshots,
Recycle Bin resources, ECR and CloudWatch logs.

Bootstrap resources are retained between deployments.

During EKS-08, only the application ECR repository was provisioned.
Both images are retained for EKS-09 rollback testing. The remaining
59 infrastructure resources have not been provisioned.

Post-destruction audits are mandatory.

## Outstanding Improvements

- Remaining controller NetworkPolicies and egress restrictions.
- Controller health probe improvements.
- NetworkPolicy enforcement and certificate renewal testing.
- Argo CD deployment, synchronisation and drift reconciliation.
- Git-based application rollback.
- Prometheus and Grafana monitoring.
- Container SBOM generation and image signing.
- Persistent storage, failover and recovery testing.
- Automated infrastructure teardown.

## References

- [EKS envelope encryption](https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html)
- [EKS version lifecycle](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html)
- [EKS Pod Identity](https://docs.aws.amazon.com/eks/latest/userguide/pod-identities.html)
- [VPC CNI network policies](https://docs.aws.amazon.com/eks/latest/userguide/cni-network-policy.html)
- [Kubernetes NetworkPolicies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
- [cert-manager Ingress](https://cert-manager.io/docs/usage/ingress/)
- [ECR image deletion](https://docs.aws.amazon.com/AmazonECR/latest/userguide/delete_image.html)
- [EBS snapshots](https://docs.aws.amazon.com/ebs/latest/userguide/ebs-snapshots.html)
