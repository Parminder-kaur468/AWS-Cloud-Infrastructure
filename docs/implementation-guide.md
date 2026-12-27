# AWS Cloud Infrastructure — Implementation Guide

## Objective
Build a small, secure AWS environment demonstrating foundational cloud networking, identity, compute, storage and observability.

## Requirements
- AWS account with MFA and billing alerts enabled.
- AWS CLI v2 and a supported browser.
- Dedicated least-privilege IAM identity or IAM Identity Center permission set.
- Defined region and disposable lab budget.

## Implementation sequence
1. Enable MFA, configure billing alerts and review service quotas.
2. Create least-privilege roles and policies. Prefer temporary credentials over long-lived access keys.
3. Design a VPC CIDR, public/private subnets, route tables and security groups.
4. Deploy a small test workload only after estimating cost. Prefer Systems Manager Session Manager over public SSH.
5. Create an S3 bucket with Block Public Access, encryption, versioning and lifecycle policy.
6. Enable CloudWatch logs, metrics and alarms.
7. Test intended connectivity, denied access paths, encryption and logging.
8. Remove lab resources and verify billable resources are stopped or deleted.

## Read-only discovery commands
- aws sts get-caller-identity
- aws configure list
- aws ec2 describe-regions
- aws s3api list-buckets

These commands inspect the configured identity and environment; they do not deploy infrastructure.

## Evidence
Sanitized architecture, resource inventory, security-group review, encryption settings, CloudWatch evidence, cost estimate and teardown confirmation.

## Safety
Never commit credentials or account secrets. Do not make S3 buckets public for convenience. Review pricing before launching resources. This is a lab plan; no AWS resources have been provisioned by this repository.