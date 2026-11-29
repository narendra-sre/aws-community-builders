#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REGION="${AWS_REGION:-ap-south-2}"
INSTANCE_ID="$(terraform -chdir="${ROOT_DIR}/terraform" output -raw instance_id)"
LOG_GROUP="$(terraform -chdir="${ROOT_DIR}/terraform" output -raw log_group_name)"

echo "== EC2 status =="
aws ec2 describe-instances \
  --instance-ids "${INSTANCE_ID}" \
  --region "${REGION}" \
  --query 'Reservations[0].Instances[0].[State.Name,InstanceType,Placement.AvailabilityZone]' \
  --output table

echo "== SSM managed instance =="
aws ssm describe-instance-information \
  --region "${REGION}" \
  --query "InstanceInformationList[?InstanceId=='${INSTANCE_ID}'].[InstanceId,PingStatus,PlatformName]" \
  --output table

echo "== CloudWatch Agent metrics =="
aws cloudwatch list-metrics \
  --namespace CWAgent \
  --dimensions Name=InstanceId,Value="${INSTANCE_ID}" \
  --region "${REGION}" \
  --output table

echo "== Log streams =="
aws logs describe-log-streams \
  --log-group-name "${LOG_GROUP}" \
  --region "${REGION}" \
  --query 'logStreams[*].[logStreamName,lastEventTimestamp]' \
  --output table

echo "== Alarms =="
aws cloudwatch describe-alarms \
  --alarm-name-prefix article-11 \
  --region "${REGION}" \
  --query 'MetricAlarms[*].[AlarmName,StateValue,MetricName,Namespace]' \
  --output table
