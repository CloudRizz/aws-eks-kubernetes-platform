# Security Review

This document records security controls, Checkov findings, engineering
decisions and deployment validation for the EKS platform.

## EKS-04: AWS Infrastructure

### Checkov Results

| Scan | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Initial source scan | 22 | 4 | 0 |
| Initial plan scan | 119 | 9 | 0 |
| Final plan scan | 133 | 11 | 0 |

### Security Controls

- Private worker nodes and restricted EKS API access.
- Encrypted gp3 root volumes and IMDSv2 enforcement.
- KMS-encrypted ECR with immutable tags and image scanning.
- EKS Pod Identity with scoped IAM trust policies.
- VPC Flow Logs and EKS control plane logging.
- Pinned Terraform module and EKS add-on versions.

### Findings and Decisions

| Check | Justification |
|---|---|
| CKV_TF_1 | Exact Terraform Registry module versions pinned instead of Git commit hashes. |
| CKV_AWS_158 | Default CloudWatch encryption retained instead of customer-managed KMS keys. |
| CKV_AWS_338 | Seven-day log retention for a disposable environment. |
| CKV_AWS_58 | EKS default envelope encryption using an AWS-owned key. |
| CKV_AWS_339 | EKS 1.36 standard support verified against AWS. |
| CKV_AWS_39 | Public API restricted to an approved IPv4 /32 CIDR, with private access enabled. |
| CKV2_AWS_5 | Security group associations verified against AWS. |
| CKV2_AWS_11 | VPC Flow Logs and successful delivery verified. |
| CKV2_AWS_19 | Elastic IP association with NAT Gateway verified. |

A single NAT Gateway, seven-day log retention and rejected-traffic
flow logs balance security, observability and cost. These decisions
would require reviewing for a long-lived production environment.

## EKS-05: Platform Controllers

### Security Controls

- Pinned Helm chart versions and immutable image digests.
- Non-root execution and read-only root filesystems.
- RuntimeDefault seccomp and restricted Linux capabilities.
- Dedicated IAM roles through EKS Pod Identity.
- VPC CNI network policy enforcement.
- NGINX ingress NetworkPolicy.

### Checkov Results

| Component | Initial Passed | Initial Failed | Final Passed | Final Failed |
|---|---:|---:|---:|---:|
| AWS Load Balancer Controller | 107 | 8 | 113 | 2 |
| NGINX Ingress Controller | 108 | 8 | 111 | 5 |
| Total | 215 | 16 | 224 | 7 |

Failed checks reduced by 56.25% without suppressing findings
in the rendered manifest scans.

### Remaining Findings

| Component | Check | Justification |
|---|---|---|
| AWS LBC | CKV_K8S_38 | ServiceAccount token required for Kubernetes API access. |
| AWS LBC | CKV2_K8S_6 | NetworkPolicy deferred due to VPC CNI port compatibility and webhook availability. |
| NGINX | CKV_K8S_25 | NET_BIND_SERVICE required for controller functionality. |
| NGINX | CKV_K8S_38 | ServiceAccount token required for Kubernetes API access. |
| NGINX | CKV_K8S_40 | Vendor-compatible non-root UID retained. |
| NGINX | CKV_K8S_8 | Readiness probe available, but no native liveness probe configuration in the pinned chart. |
| NGINX | CKV2_K8S_6 | NetworkPolicy managed separately through Terraform and validated at runtime. |

### Network Policy

| Traffic | Port | Access |
|---|---:|---|
| HTTP | 80 | Allowed |
| HTTPS | 443 | Allowed |
| Metrics | 9113 | Monitoring namespace only |
| Other incoming pod traffic | Other | Denied |
| Egress | All | Unrestricted |

### Deployment Validation

- Provisioned 60 infrastructure and seven platform resources.
- Verified two healthy worker nodes and two replicas of each controller.
- Confirmed an active internet-facing NLB with healthy targets.
- Validated HTTP connectivity and network policy enforcement on both nodes.

| Connectivity Test | Result |
|---|---|
| HTTP through NLB | Passed |
| Same-node HTTP to both NGINX pods | Passed |
| Readiness endpoint access from test pods | Blocked as expected |
| Cross-node direct HTTP | Blocked by worker security group |

## EKS-06: DNS and TLS

### Security Controls

- Pinned ExternalDNS and cert-manager charts and image digests.
- Dedicated Pod Identity roles with scoped trust policies.
- Restricted Route 53 write permissions to the delegated hosted zone.
- Separated application DNS permissions from ACME challenge permissions.
- Configured staging and production Let's Encrypt ClusterIssuers.
- Added ingress NetworkPolicies for DNS and certificate controllers.

### Checkov Results

| Component | Initial Passed | Initial Failed | Final Passed | Final Failed |
|---|---:|---:|---:|---:|
| ExternalDNS | 99 | 4 | 101 | 2 |
| cert-manager | 510 | 24 | 518 | 16 |
| Total | 609 | 28 | 619 | 18 |

Failed checks reduced by 35.71% without suppressing findings.

The platform Terraform source scan passed 58 checks with no failures
or skipped checks.

### Remaining Findings

| Check | Justification |
|---|---|
| CKV_K8S_38 | Controllers require ServiceAccount tokens for Kubernetes API access. |
| CKV_K8S_40 | Vendor-compatible non-root UIDs retained for cert-manager components. |
| CKV_K8S_8 | Pinned cainjector chart lacks native liveness probe configuration. |
| CKV_K8S_9 | Native readiness probe configuration unavailable for selected cert-manager components. |
| CKV_K8S_155 | CA injector requires admission webhook permissions. |
| CKV2_K8S_6 | Selected NetworkPolicies are managed through Terraform and excluded from standalone Helm scans. |

### Network Policies

| Component | Port | Access |
|---|---:|---|
| ExternalDNS | 7979 | Monitoring namespace only |
| cert-manager controller | 9402 | Monitoring namespace only |
| cert-manager cainjector | 9402 | Monitoring namespace only |

Egress remains unrestricted. The cert-manager webhook and startup
API check Job were excluded from these policies to avoid disrupting
installation and admission webhook availability.

### Deployment Validation

- Provisioned 60 infrastructure and 20 platform resources.
- Deployed a temporary hardened application using its ECR image digest.
- Verified automatic Route 53 A and TXT record creation.
- Confirmed staging and production certificate issuance using DNS-01.
- Validated authoritative and public DNS resolution.
- Verified trusted HTTPS with HTTP 200 and successful browser access.
- Confirmed automated DNS record removal during teardown.

Certificate renewal and the new NetworkPolicy enforcement were not
independently tested.

## Troubleshooting

| Issue | Resolution |
|---|---|
| Non-root test container failed to start | Verified the image UID and configured `runAsUser: 100` without disabling non-root enforcement. |
| Cross-node HTTP timed out | Identified worker security group restrictions and validated NGINX using same-node test pods without widening access. |
| Admission webhook unavailable during installation | Added explicit Terraform dependencies on the AWS Load Balancer Controller. |
| ACME account registration rejected | Replaced the placeholder email in local Terraform variables. |
| Browser returned NXDOMAIN | Verified public DNS and HTTPS independently, then resolved the client-side issue using alternative DNS resolution. |
| ECR repository deletion failed | Removed remaining untagged image manifests by digest while retaining `force_delete = false`. |

## EKS-07: Terraform CI/CD

- GitHub OIDC authentication without stored AWS access keys.
- Dedicated infrastructure planning role with scoped permissions.
- Automated Terraform formatting, validation and Checkov scanning.
- Resource-specific Checkov baseline for seven existing bootstrap findings.
- Protected main branch with mandatory CI checks.
- Manual deployment approval restricted to main.

### Validation

- Deliberately invalid Terraform configuration rejected by CI.
- Successful infrastructure plan reporting 60 proposed resources.
- Deployment approval gate tested successfully without provisioning resources.
- Gitleaks scanned 16 historical commits with no leaks detected.

Terraform apply and destroy remain manual to control costs and
avoid unintended infrastructure changes. Automated deployment
approval was validated separately without granting AWS write access.

## Teardown and Cost Management

Application Ingress resources were removed while ExternalDNS was
running, allowing automatic DNS record cleanup.

The NGINX LoadBalancer Service was removed before destroying the
platform, allowing the AWS Load Balancer Controller to remove the NLB.

All 80 Terraform resources were destroyed following EKS-06 validation.
Both platform and infrastructure states were confirmed empty.

### Cleanup Audit

All 13 AWS resource checks passed, covering:

- EKS clusters and EC2 instances.
- Project VPC, NAT Gateways and load balancers.
- Target groups and Elastic IP addresses.
- EBS volumes and owned snapshots.
- EBS snapshots and volumes in the Recycle Bin.
- Project ECR repositories and CloudWatch log groups.

Only bootstrap resources are intentionally retained between deployments.
The delegated hosted zone returned to its original NS and SOA records.

Existing portfolio infrastructure remained untouched and the portfolio
website returned HTTP 200 after teardown.

Post-destruction audits are mandatory to identify orphaned resources
and prevent unintended charges.

## Outstanding Improvements

- NetworkPolicies for the AWS Load Balancer Controller and excluded
  cert-manager components.
- Controller egress restrictions and health probe improvements.
- Runtime validation of monitoring and DNS controller NetworkPolicies.
- Certificate renewal testing.
- Persistent storage, application failover and recovery testing.
- Automated deployment, security scanning and teardown.

## References

- [EKS envelope encryption](https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html)
- [EKS version lifecycle](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html)
- [EKS Pod Identity](https://docs.aws.amazon.com/eks/latest/userguide/pod-identities.html)
- [VPC CNI network policies](https://docs.aws.amazon.com/eks/latest/userguide/cni-network-policy.html)
- [Kubernetes NetworkPolicies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
- [cert-manager Ingress configuration](https://cert-manager.io/docs/usage/ingress/)
- [ECR image deletion](https://docs.aws.amazon.com/AmazonECR/latest/userguide/delete_image.html)
- [EBS snapshots](https://docs.aws.amazon.com/ebs/latest/userguide/ebs-snapshots.html)
