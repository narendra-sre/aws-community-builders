#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export AWS_REGION="${AWS_REGION:-ap-south-2}"
export AWS_DEFAULT_REGION="${AWS_REGION}"

command -v terraform >/dev/null || { echo "terraform is required"; exit 1; }
command -v aws >/dev/null || { echo "AWS CLI is required"; exit 1; }

cd "${ROOT_DIR}/terraform"
if ! terraform output -raw cloudtrail_bucket_name >/dev/null 2>&1; then
  echo "No deployed Article 12 state/output found; nothing to clean."
  exit 0
fi

BUCKET="$(terraform output -raw cloudtrail_bucket_name)"
echo "This will empty only the Article 12 CloudTrail bucket: ${BUCKET}"
read -r -p "Type the exact bucket name to continue: " CONFIRM
if [[ "${CONFIRM}" != "${BUCKET}" ]]; then
  echo "Confirmation did not match. Aborting."
  exit 1
fi

aws cloudtrail stop-logging --name "$(terraform output -raw cloudtrail_name)" || true
aws s3 rm "s3://${BUCKET}" --recursive || true
terraform destroy
