#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

terraform -chdir=terraform init
terraform -chdir=terraform fmt -recursive
terraform -chdir=terraform validate
terraform -chdir=terraform plan

echo
read -r -p "Review the plan. Type APPLY to create Article 11 resources: " CONFIRM
[[ "${CONFIRM}" == "APPLY" ]] || { echo "Apply cancelled."; exit 0; }

terraform -chdir=terraform apply -auto-approve
terraform -chdir=terraform output
