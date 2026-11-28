#!/usr/bin/env bash
set -Eeuo pipefail

# Destructive cleanup helper for this Article 10 lab.
# Deletes recovery points in the dedicated project vault, the separately
# restored EBS volume, then resources tracked by this Terraform state.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REGION="${AWS_REGION:-ap-south-2}"
VAULT_NAME="${BACKUP_VAULT_NAME:-article-10-backup-vault}"
RESTORED_VOLUME_ID="${RESTORED_VOLUME_ID:-vol-0923e8f2e687e5a4a}"

command -v aws >/dev/null 2>&1 || { echo "ERROR: aws CLI is required."; exit 1; }
command -v terraform >/dev/null 2>&1 || { echo "ERROR: Terraform is required."; exit 1; }
[[ -d "${ROOT_DIR}/terraform" ]] || { echo "ERROR: terraform directory not found."; exit 1; }

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
CALLER_ARN="$(aws sts get-caller-identity --query Arn --output text)"

echo
echo "DESTRUCTIVE ARTICLE 10 CLEANUP"
echo "Account:          ${ACCOUNT_ID}"
echo "Caller:           ${CALLER_ARN}"
echo "Region:           ${REGION}"
echo "Backup vault:     ${VAULT_NAME}"
echo "Restored volume:  ${RESTORED_VOLUME_ID}"
echo
echo "This deletes ALL recovery points in the named vault, deletes the specified"
echo "restored volume, and runs terraform destroy for this project's state."
echo "Do not continue if the vault contains backups you need to keep."
echo

read -r -p "Type account ID ${ACCOUNT_ID} to continue: " CONFIRM_ACCOUNT
[[ "${CONFIRM_ACCOUNT}" == "${ACCOUNT_ID}" ]] || { echo "Account mismatch; exiting."; exit 1; }

read -r -p "Type DELETE-ARTICLE-10 to confirm: " CONFIRM_DELETE
[[ "${CONFIRM_DELETE}" == "DELETE-ARTICLE-10" ]] || { echo "Confirmation mismatch; exiting."; exit 1; }

# Delete recovery points from the dedicated vault.
if aws backup describe-backup-vault --backup-vault-name "${VAULT_NAME}" --region "${REGION}" >/dev/null 2>&1; then
  mapfile -t RECOVERY_POINT_ARNS < <(
    aws backup list-recovery-points-by-backup-vault \
      --backup-vault-name "${VAULT_NAME}" \
      --region "${REGION}" \
      --query 'RecoveryPoints[].RecoveryPointArn' \
      --output text | tr '\t' '\n' | sed '/^$/d'
  )

  for ARN in "${RECOVERY_POINT_ARNS[@]}"; do
    echo "Deleting recovery point: ${ARN}"
    aws backup delete-recovery-point \
      --backup-vault-name "${VAULT_NAME}" \
      --recovery-point-arn "${ARN}" \
      --region "${REGION}"
  done

  if ((${#RECOVERY_POINT_ARNS[@]} > 0)); then
    echo "Waiting for recovery-point deletions to propagate..."
    sleep 10
  fi
else
  echo "Vault not found; skipping recovery-point deletion."
fi

# The restored volume was created by AWS Backup and is not in Terraform state.
VOLUME_STATE="$(
  aws ec2 describe-volumes --volume-ids "${RESTORED_VOLUME_ID}" \
    --region "${REGION}" --query 'Volumes[0].State' --output text 2>/dev/null || true
)"

if [[ -n "${VOLUME_STATE}" && "${VOLUME_STATE}" != "None" ]]; then
  ATTACHMENT_STATE="$(
    aws ec2 describe-volumes --volume-ids "${RESTORED_VOLUME_ID}" \
      --region "${REGION}" --query 'Volumes[0].Attachments[0].State' \
      --output text 2>/dev/null || true
  )"

  if [[ "${ATTACHMENT_STATE}" == "attached" || "${ATTACHMENT_STATE}" == "attaching" ]]; then
    echo "Detaching restored volume ${RESTORED_VOLUME_ID}..."
    aws ec2 detach-volume --volume-id "${RESTORED_VOLUME_ID}" --region "${REGION}" >/dev/null
    aws ec2 wait volume-available --volume-ids "${RESTORED_VOLUME_ID}" --region "${REGION}"
  fi

  echo "Deleting restored volume ${RESTORED_VOLUME_ID}..."
  aws ec2 delete-volume --volume-id "${RESTORED_VOLUME_ID}" --region "${REGION}"
else
  echo "Restored volume not found; skipping."
fi

echo "Running Terraform destroy..."
terraform -chdir="${ROOT_DIR}/terraform" destroy -var="region=${REGION}" -auto-approve

echo
echo "Cleanup commands completed. Verify the AWS Console and Terraform state."
