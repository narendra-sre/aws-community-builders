#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/terraform"
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
read -r -p "Review the plan. Type APPLY to create billable AWS resources: " answer
[[ "$answer" == "APPLY" ]] || { echo "Cancelled."; exit 0; }
terraform apply tfplan
