# Evidence checklist

Capture evidence only after deploying and verifying in your AWS account.

Suggested screenshots:
1. API Gateway REST API and prod stage.
2. Lambda configuration showing active tracing.
3. CloudWatch successful invocation log.
4. CloudWatch deliberate error log.
5. CloudWatch dashboard with populated datapoints.
6. CloudWatch alarms.
7. X-Ray trace/service map.
8. CloudTrail trail status.
9. CloudTrail Event History.
10. S3 bucket containing CloudTrail delivery objects.

Do not include credentials, tokens, Terraform state, tfvars, or sensitive account data.
