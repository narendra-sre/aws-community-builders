# EC2 Observability with Amazon CloudWatch

Terraform lab that provisions an Amazon Linux EC2 instance and configures CloudWatch Agent, OS metrics, system logs, alarms, a dashboard, and an SNS alarm target.

## Features

- EC2 with no inbound SSH rule; access through Systems Manager Session Manager.
- CloudWatch Agent for memory and disk metrics.
- CloudWatch Logs collection for `/var/log/messages`.
- CPU, memory, and disk alarms.
- CloudWatch dashboard.
- SNS topic used as the alarm action target (no email subscription by default).

## Prerequisites

- AWS CLI configured with permissions to create the resources.
- Terraform 1.6 or later.
- AWS region `ap-south-2`.
- Existing default VPC and subnet.

## Deploy

```bash
./scripts/deploy.sh
```

Or run Terraform manually:

```bash
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

## Verify

```bash
./scripts/verify.sh
```

Connect to the instance:

```bash
aws ssm start-session \
  --target "$(terraform -chdir=terraform output -raw instance_id)" \
  --region ap-south-2
```

See `ARTICLE.md` for agent checks, metrics/log validation, alarm review, evidence checklist, and troubleshooting.

## Evidence

- `evidence/screenshots/` — genuine console and terminal screenshots.
- `evidence/results/` — CLI output files.
- `images/architecture.png` — architecture diagram.

## Cleanup

Review and run:

```bash
./scripts/destroy.sh
```

## Cost

EC2, EBS, CloudWatch metrics, log ingestion/storage, dashboards, alarms, and SNS may incur charges. Check current regional pricing and clean up the lab when finished.
