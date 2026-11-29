#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REGION="${AWS_REGION:-ap-south-2}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

echo "About to destroy Article 11 Terraform resources."
echo "AWS account: ${ACCOUNT_ID}"
echo "Region:      ${REGION}"
read -r -p "Type the account ID to confirm: " CONFIRM
[[ "${CONFIRM}" == "${ACCOUNT_ID}" ]] || { echo "Account mismatch; exiting."; exit 1; }

terraform -chdir="${ROOT_DIR}/terraform" destroy -var="aws_region=${REGION}"
