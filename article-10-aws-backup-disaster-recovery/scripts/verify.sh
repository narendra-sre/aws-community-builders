#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/terraform"
REGION="$(terraform output -raw region)"
INSTANCE="$(terraform output -raw instance_id)"
VOLUME="$(terraform output -raw data_volume_id)"
VAULT="$(terraform output -raw backup_vault_name)"
echo "EC2 status:"
aws ec2 describe-instances --instance-ids "$INSTANCE" --region "$REGION" --query 'Reservations[0].Instances[0].{State:State.Name,AZ:Placement.AvailabilityZone}' --output table
echo "EBS status:"
aws ec2 describe-volumes --volume-ids "$VOLUME" --region "$REGION" --query 'Volumes[0].{State:State,Encrypted:Encrypted,Size:Size}' --output table
echo "Backup vault:"
aws backup describe-backup-vault --backup-vault-name "$VAULT" --region "$REGION" --output table
echo "SSM registration (may take a few minutes):"
aws ssm describe-instance-information --region "$REGION" --filters "Key=InstanceIds,Values=$INSTANCE" --output table
