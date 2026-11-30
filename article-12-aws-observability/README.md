# Article 12 — End-to-End AWS Observability

This starter project deploys a small API-backed Lambda application and demonstrates three observability perspectives:

- **Metrics and logs:** Amazon CloudWatch
- **Distributed request tracing:** AWS X-Ray (API Gateway REST API + Lambda active tracing)
- **AWS API auditing:** AWS CloudTrail management events delivered to a dedicated S3 bucket

All infrastructure is provisioned with Terraform.

> **Status:** Starter implementation. Deploy and run the verification steps before claiming any result in the article. The included article is a draft with placeholders for your actual evidence.

## Architecture

```text
Client
  |
  v
API Gateway REST API (stage tracing + access logs)
  |
  v
AWS Lambda (active X-Ray tracing)
  |                 \
  |                  \--> CloudWatch Logs
  v
CloudWatch metrics / alarms / dashboard

AWS account management activity
  |
  v
CloudTrail (single-region management events)
  |
  v
Encrypted S3 bucket (30-day lifecycle)
```

## Prerequisites

- AWS CLI v2 configured with a profile/identity allowed to create IAM, Lambda, API Gateway, CloudWatch, CloudTrail and S3 resources.
- Terraform >= 1.6.
- Python 3.10+ (only needed for the verification helper).
- `curl`, `jq`, and `zip` (zip is not needed by Terraform; the Lambda package is built by Terraform).

Use a dedicated non-production AWS account if possible. Select the AWS region deliberately; the default is `ap-south-2`.

## Deploy

From the project root:

```bash
chmod +x scripts/*.sh
./scripts/deploy.sh
```

Or run Terraform manually:

```bash
cd terraform
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output -raw api_invoke_url
```

You can set a different region before deployment:

```bash
AWS_REGION=ap-south-2 ./scripts/deploy.sh
```

Terraform creates a unique CloudTrail S3 bucket name using a random suffix. Do not commit Terraform state or `terraform.tfvars`.

## Verify

After deployment:

```bash
./scripts/verify.sh
```

The verification script:
1. Calls the API's normal route and checks for HTTP 200.
2. Calls `/error` to deliberately raise a Lambda exception and checks for a non-200 response.
3. Queries CloudTrail Event History for recent management events.
4. Prints the CloudWatch log group and dashboard names for console inspection.

Allow a few minutes for CloudWatch metrics, X-Ray traces and CloudTrail delivery to become visible. CloudTrail Event History is generally available independently of S3 trail delivery; S3 delivery is asynchronous.

Manual checks:

```bash
aws lambda get-function-configuration \
  --function-name "$(cd terraform && terraform output -raw lambda_function_name)" \
  --query '{FunctionName:FunctionName,TracingConfig:TracingConfig,State:State}'
```

```bash
aws cloudtrail describe-trails --include-shadow-trails \
  --query 'trailList[].{Name:Name,S3BucketName:S3BucketName,IsMultiRegionTrail:IsMultiRegionTrail}'
```

```bash
aws xray get-trace-summaries \
  --start-time "$(date -u -d '15 minutes ago' +%Y-%m-%dT%H:%M:%SZ)" \
  --end-time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --region "${AWS_REGION:-ap-south-2}"
```

If your local `date` implementation does not support `-d`, choose the time range in the X-Ray console instead.

## Expected evidence

Capture genuine screenshots from your own account:

- API Gateway REST API and deployed stage.
- Lambda function configuration showing Active tracing.
- CloudWatch Lambda log stream containing a successful request.
- CloudWatch log stream containing the deliberate error.
- CloudWatch dashboard showing API/Lambda metrics.
- CloudWatch alarms and their current states.
- X-Ray service map or trace details for a request.
- CloudTrail Event History showing relevant management events.
- S3 bucket containing CloudTrail log objects after delivery.

Save screenshots under `evidence/screenshots/`. Save sanitized CLI output under `evidence/cli/`. Never include credentials, access tokens, account secrets, or Terraform state.

## Cost and cleanup

This project uses services that can incur charges. CloudWatch log ingestion/storage, API Gateway requests, X-Ray trace recording, S3 storage/requests, and CloudTrail trail delivery/storage may incur costs according to current regional pricing and account entitlements. Keep the test short and destroy resources when finished.

```bash
./scripts/destroy.sh
```

CloudTrail S3 bucket cleanup can fail if log objects remain. The destroy script first attempts to empty the project's bucket, then runs Terraform destroy. Review the bucket name carefully before allowing deletion. The script only empties the bucket whose name is returned by this project's Terraform state.

## Security notes

- The Lambda execution role is limited to writing its own CloudWatch logs and X-Ray trace data.
- API Gateway access logs are retained for 7 days.
- Lambda logs are retained for 7 days.
- CloudTrail logs are encrypted with S3-managed encryption and expire after 30 days.
- The API is public for this demonstration. Do not put sensitive business logic or data behind it.
- The CloudTrail trail records management events for this region, not S3 object-level data events.
- X-Ray sampling is configured at the API Gateway stage and may sample rather than retain every request.

## Repository hygiene

`.gitignore` excludes Terraform state, plans, local variables, and generated build files. Before publishing, inspect the repository and ensure no `.tfstate`, `.tfvars`, credentials, or account-sensitive data are committed.
