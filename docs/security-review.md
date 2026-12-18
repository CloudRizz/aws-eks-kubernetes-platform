# Infrastructure Security Review

## Security Scanning

Checkov was used to scan Terraform source code, external modules and the Terraform execution plan before deployment.

| Scan | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Initial source scan | 22 | 4 | 0 |
| Initial plan scan | 119 | 9 | 0 |
| Final plan scan | 133 | 11 | 0 |

## Security Improvements

- Explicit Availability Zone selection.
- KMS encryption for Amazon ECR.
- VPC Flow Logs with CloudWatch delivery.
- Restricted Kubernetes API endpoint access.
- EKS Pod Identity with scoped IAM trust policies.
- Encrypted worker root volumes and IMDSv2 enforcement.

## Security Exceptions and Findings

| Check | Decision | Justification |
|---|---|---|
| CKV_TF_1 | Scoped exception | Exact Terraform Registry module versions are pinned instead of Git commit hashes. |
| CKV_AWS_158 | Accepted | CloudWatch provides default encryption at rest. Customer-managed KMS keys are not required for this disposable environment. |
| CKV_AWS_338 | Accepted | Seven-day log retention is appropriate for the short-lived environment. |
| CKV_AWS_58 | Accepted | EKS 1.36 provides default envelope encryption using an AWS-owned key. |
| CKV_AWS_339 | Verified | AWS confirmed Kubernetes 1.36 is under standard support until 2 August 2027. |
| CKV_AWS_39 | Accepted | Public API access is restricted to an explicitly permitted IPv4 /32 CIDR. Private endpoint access is enabled. |
| CKV2_AWS_5 | Verified | Cluster and node security groups were associated with two and four network interfaces respectively. |
| CKV2_AWS_11 | Verified | VPC Flow Logs were active with successful CloudWatch delivery. |
| CKV2_AWS_19 | Verified | The Elastic IP was allocated to the available NAT Gateway. |

## Architectural Trade-offs

The environment uses a single NAT Gateway, seven-day log retention and rejected-traffic VPC Flow Logs to balance security, observability and cost.

A long-lived production environment would require a separate review of availability, encryption key management, log retention and private API access.

## Deployment Validation

- 60 Terraform resources successfully provisioned.
- Two Ready EKS worker nodes.
- Twelve running Kubernetes system pods.
- Successful VPC Flow Logs delivery.
- 60 Terraform resources successfully destroyed.
- Teardown verified against AWS.

The final scan findings were reviewed individually rather than globally disabling Checkov policies.

## References

- [EKS default envelope encryption](https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html)
- [CloudWatch Logs data protection](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/data-protection.html)
- [EKS Kubernetes version lifecycle](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html)