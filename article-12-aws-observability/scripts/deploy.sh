#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export AWS_REGION="${AWS_REGION:-ap-south-2}"
export AWS_DEFAULT_REGION="${AWS_REGION}"

command -v terraform >/dev/null || { echo "terraform is required"; exit 1; }
command -v aws >/dev/null || { echo "AWS CLI is required"; exit 1; }

aws sts get-caller-identity >/dev/null

cd "${ROOT_DIR}/terraform"
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=article12.tfplan
terraform apply article12.tfplan
rm -f article12.tfplan

echo
echo "Deployment complete. API endpoint:"
terraform output -raw api_invoke_url
