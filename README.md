# AWS Cloud Infrastructure — Secure Networking, Identity and Operations

> **Project status:** Starter documentation and read-only CLI discovery are committed. No AWS infrastructure has been provisioned by this repository. Review permissions and cost before running resource-creating commands.

## Table of Contents
- [Project Overview](#project-overview)
- [Architecture Overview](#architecture-overview)
- [Prerequisites](#prerequisites)
- [AWS Account and CLI Setup](#aws-account-and-cli-setup)
- [VPC and Networking](#vpc-and-networking)
- [IAM and Security Configuration](#iam-and-security-configuration)
- [Compute Layer](#compute-layer)
- [Object Storage](#object-storage)
- [Monitoring and Logging](#monitoring-and-logging)
- [Validation and Cost Management](#validation-and-cost-management)
- [Troubleshooting](#troubleshooting)
- [Security Best Practices](#security-best-practices)
- [Repository Contents](#repository-contents)
- [Project Status](#project-status)
- [Contributing](#contributing)

## Project Overview
A staged AWS foundation project demonstrating secure networking, identity, compute, object storage, and observability in a disposable learning environment.

## Architecture Overview
~~~mermaid
flowchart TD
 USER[Administrator] --> IAM[IAM Identity Center / Least Privilege]
 IAM --> VPC[VPC]
 VPC --> PUB[Public Subnet]
 VPC --> PRIV[Private Subnet]
 PUB --> IGW[Internet Gateway]
 PRIV --> NAT[NAT Gateway - Optional and Costed]
 PRIV --> EC2[Private EC2 Workload]
 EC2 --> S3[Private S3 Bucket]
 EC2 --> CW[CloudWatch]
 ADMIN[Admin] --> SSM[Systems Manager Session Manager]
 SSM --> EC2
~~~
This is a reference design, not a deployed environment. See [diagram source](docs/architecture-diagram.mmd).

## Prerequisites
AWS account with root MFA protected, least-privilege role/Identity Center, AWS CLI v2, Git, selected region, budget alert, quota review, and a disposable lab plan.

## AWS Account and CLI Setup
Install AWS CLI v2 using official AWS instructions. Prefer SSO/temporary credentials. Verify:

~~~bash
aws --version
aws configure list
aws sts get-caller-identity
aws ec2 describe-regions --output table
~~~

The included [discovery script](examples/aws-cli-discovery.sh) is read-only. Never put access keys in scripts or Git.

## VPC and Networking
Plan a non-overlapping CIDR, public/private subnets across availability zones, route tables, and security groups. Attach an Internet Gateway only for required public paths. Consider NAT Gateway only after cost review; VPC endpoints may be appropriate. Restrict traffic to required sources, destinations, and ports.

## IAM and Security Configuration
Use roles and temporary credentials, least-privilege policies, MFA, reviewed trust policies, Secrets Manager/Parameter Store for application secrets, and CloudTrail for audit visibility. Avoid long-lived user access keys.

## Compute Layer
Deploy a small workload only after cost estimation. Prefer private subnets and Systems Manager Session Manager instead of public SSH. Use instance profiles, patching, tags, and cleanup policies.

## Object Storage
Create a private S3 bucket with Block Public Access, encryption, versioning where required, lifecycle rules, and tightly scoped policies. Validate both permitted and denied access.

## Monitoring and Logging
Use CloudWatch metrics, logs, alarms, and retention settings. Define alert ownership and avoid logging credentials or personal data.

## Validation and Cost Management
Check account identity and region before changes. Inspect routes, security groups, IAM, bucket public-access settings, encryption, and logs. Test allowed/denied paths. Review billing and remove lab resources.

## Troubleshooting
| Issue | Checks |
|---|---|
| CLI access denied | Caller identity, role, policy, boundary, region |
| Instance unreachable | Routes, security groups, NACLs, SSM agent/role |
| S3 access denied | IAM policy, bucket policy, KMS permission, object path |
| Missing metrics/logs | Instance role, agent, endpoint/network, region |
| Unexpected cost | NAT, volumes, public IPv4, load balancers, snapshots, data transfer |

## Security Best Practices
MFA, least privilege, private networking, encryption, CloudTrail, budget alerts, short-lived credentials, and documented teardown. Never commit keys, certificates, or account-sensitive output.

## Repository Contents
- [Implementation guide](docs/implementation-guide.md)
- [Architecture diagram](docs/architecture-diagram.mmd)
- [Portfolio page](docs/index.html)
- [Read-only discovery script](examples/aws-cli-discovery.sh)

## Project Status
Documentation and read-only discovery examples are present. No VPC, EC2, S3, IAM, or CloudWatch resources are claimed as deployed.

## Contributing
Use feature branches and pull requests. Validate shell changes and keep example identifiers non-sensitive.
