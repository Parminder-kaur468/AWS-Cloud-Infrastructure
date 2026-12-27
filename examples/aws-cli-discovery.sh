#!/usr/bin/env bash
set -euo pipefail

# Read-only AWS CLI discovery checks. Requires AWS CLI v2 and configured credentials.
# This script does not create or modify AWS resources.

command -v aws >/dev/null 2>&1 || {
  echo "AWS CLI is not installed." >&2
  exit 1
}

echo "== Caller identity =="
aws sts get-caller-identity

echo "== CLI configuration summary =="
aws configure list

echo "== Enabled regions =="
aws ec2 describe-regions --query 'Regions[].RegionName' --output table

echo "Discovery complete. Review output for sensitive account metadata before sharing."