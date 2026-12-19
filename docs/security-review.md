# Security Review

## EKS-04: AWS Infrastructure

### Checkov Results

| Scan | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Initial source scan | 22 | 4 | 0 |
| Initial plan scan | 119 | 9 | 0 |
| Final plan scan | 133 | 11 | 0 |

### Security Improvements

- Private worker nodes and restricted EKS API access.
- Encrypted gp3 root volumes and IMDSv2 enforcement.
- KMS-encrypted ECR repository with immutable tags and image scanning.
- EKS Pod Identity with scoped IAM trust policies.
- VPC Flow Logs and EKS control plane logging.
- Pinned Terraform module and EKS add-on versions.

### Findings and Decisions

| Check | Justification |
|---|---|
| CKV_TF_1 | Exact Terraform Registry module versions pinned instead of Git commit hashes. |
| CKV_AWS_158 | Default CloudWatch encryption retained instead of customer-managed KMS keys. |
| CKV_AWS_338 | Seven-day log retention appropriate for a disposable environment. |
| CKV_AWS_58 | EKS default envelope encryption using an AWS-owned key. |
| CKV_AWS_339 | EKS 1.36 standard support verified against AWS. |
| CKV_AWS_39 | Public API restricted to an approved IPv4 /32 CIDR, with private access enabled. |
| CKV2_AWS_5 | Security group associations verified against AWS. |
| CKV2_AWS_11 | VPC Flow Logs and successful delivery verified. |
| CKV2_AWS_19 | Elastic IP association with NAT Gateway verified. |

A single NAT Gateway, short log retention and rejected-traffic
flow logs reduce costs. These decisions would need reviewing for
a long-lived production environment.

## EKS-05: Platform Controllers

### Security Improvements

- Pinned Helm chart versions and container image digests.
- Non-root execution and read-only root filesystems.
- RuntimeDefault seccomp and restricted Linux capabilities.
- Dedicated IAM permissions through EKS Pod Identity.
- VPC CNI network policy enforcement.
- NGINX ingress NetworkPolicy.

### Checkov Results

| Component | Initial Passed | Initial Failed | Final Passed | Final Failed |
|---|---:|---:|---:|---:|
| AWS Load Balancer Controller | 107 | 8 | 113 | 2 |
| NGINX Ingress Controller | 108 | 8 | 111 | 5 |
| Total | 215 | 16 | 224 | 7 |

Failed checks reduced by 56.25%, with no findings suppressed
in the rendered manifest scans.

### Remaining Findings

| Component | Check | Justification |
|---|---|---|
| AWS LBC | CKV_K8S_38 | ServiceAccount token required for Kubernetes API access. |
| AWS LBC | CKV2_K8S_6 | NetworkPolicy deferred due to VPC CNI port compatibility and webhook availability requirements. |
| NGINX | CKV_K8S_25 | NET_BIND_SERVICE retained for controller functionality. |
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

- 60 infrastructure and seven platform resources provisioned.
- Two healthy EKS worker nodes.
- Two replicas of each platform controller.
- Active internet-facing NLB with healthy targets on ports 80 and 443.
- External HTTP connectivity verified.
- Network policy enforcement tested on both worker nodes.

| Connectivity Test | Result |
|---|---|
| HTTP through NLB | Passed |
| Same-node HTTP to both NGINX pods | Passed |
| Readiness endpoint access from test pods | Blocked as expected |
| Cross-node direct HTTP | Blocked by worker security group |

### Troubleshooting

**Non-root container configuration**

A temporary test pod failed because Kubernetes could not verify
the image's named user. The image UID was confirmed locally and
runAsUser: 100 was configured without disabling runAsNonRoot.

**Cross-node connectivity**

Direct HTTP traffic between worker nodes timed out because the
worker security group did not permit TCP port 80 from other nodes.

Connectivity was validated using same-node test pods without
relaxing security group rules. Both NLB targets remained healthy.

### Outstanding Improvements

- AWS Load Balancer Controller NetworkPolicy.
- NGINX egress restrictions and liveness probe configuration.
- Metrics connectivity validation.
- Application ingress routing, DNS and TLS.
- Persistent storage and failover testing.

## Teardown and Cost Management

The NGINX LoadBalancer Service was removed before destroying
the platform and infrastructure, allowing the AWS Load Balancer
Controller to clean up the NLB.

Both Terraform states were verified as empty.

### Cleanup Audit

All 13 resource checks passed, covering:

- EKS, EC2, VPC and NAT Gateways.
- Network Load Balancer and Elastic IPs.
- ECR repositories.
- Project-tagged and regional EBS volumes.
- Owned EBS snapshots and Recycle Bin storage.
- Project CloudWatch log groups.

Only bootstrap resources are intentionally retained between
deployments. Existing portfolio infrastructure is excluded
from project destruction.

The portfolio website returned HTTP 200 after teardown.

A post-destruction resource audit is mandatory to prevent
unintended charges from retained or orphaned AWS resources.

## References

- [EKS envelope encryption](https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html)
- [EKS version lifecycle](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html)
- [EKS Pod Identity](https://docs.aws.amazon.com/eks/latest/userguide/pod-identities.html)
- [VPC CNI network policies](https://docs.aws.amazon.com/eks/latest/userguide/cni-network-policy.html)
- [Kubernetes Network Policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)
- [EBS snapshots](https://docs.aws.amazon.com/ebs/latest/userguide/ebs-snapshots.html)
