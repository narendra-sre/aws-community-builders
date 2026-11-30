#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export AWS_REGION="${AWS_REGION:-ap-south-2}"
export AWS_DEFAULT_REGION="${AWS_REGION}"

command -v terraform >/dev/null || { echo "terraform is required"; exit 1; }
command -v aws >/dev/null || { echo "AWS CLI is required"; exit 1; }
command -v curl >/dev/null || { echo "curl is required"; exit 1; }

cd "${ROOT_DIR}/terraform"
API_URL="$(terraform output -raw api_invoke_url)"
FUNCTION_NAME="$(terraform output -raw lambda_function_name)"
TRAIL_NAME="$(terraform output -raw cloudtrail_name)"
DASHBOARD_NAME="$(terraform output -raw cloudwatch_dashboard_name)"
LOG_GROUP="$(terraform output -raw lambda_log_group)"

echo "1) Testing successful API request..."
SUCCESS_CODE="$(curl -sS -o /tmp/article12-success.json -w '%{http_code}' "${API_URL}")"
cat /tmp/article12-success.json
echo
if [[ "${SUCCESS_CODE}" != "200" ]]; then
  echo "Expected HTTP 200; received ${SUCCESS_CODE}"
  exit 1
fi

echo "2) Triggering intentional Lambda exception..."
ERROR_CODE="$(curl -sS -o /tmp/article12-error.json -w '%{http_code}' "${API_URL}error")"
echo "HTTP status from /error: ${ERROR_CODE}"
if [[ "${ERROR_CODE}" == "200" ]]; then
  echo "Expected a non-200 response from /error"
  exit 1
fi

echo "3) Checking Lambda tracing configuration..."
aws lambda get-function-configuration \
  --function-name "${FUNCTION_NAME}" \
  --query '{FunctionName:FunctionName,TracingConfig:TracingConfig,State:State}'

echo "4) Checking CloudTrail trail status..."
aws cloudtrail get-trail-status --name "${TRAIL_NAME}" \
  --query '{IsLogging:IsLogging,LatestDeliveryTime:LatestDeliveryTime,LatestDeliveryError:LatestDeliveryError}'

echo "5) Looking up recent CloudTrail management events..."
START_TIME="$(date -u -d '30 minutes ago' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || true)"
if [[ -n "${START_TIME}" ]]; then
  aws cloudtrail lookup-events \
    --start-time "${START_TIME}" \
    --max-results 10 \
    --query 'Events[].{EventTime:EventTime,EventName:EventName,Username:Username}' \
    || true
else
  echo "Could not calculate start time automatically; inspect CloudTrail Event history in the console."
fi

echo "6) Resource references for console validation:"
echo "Lambda log group: ${LOG_GROUP}"
echo "CloudWatch dashboard: ${DASHBOARD_NAME}"
echo "API URL: ${API_URL}"
echo
echo "Allow time for metrics, X-Ray traces and S3 trail delivery to appear."
echo "This script's successful completion does not by itself prove all telemetry has arrived."
