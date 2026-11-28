# AWS Backup and Disaster Recovery with Terraform

Terraform lab demonstrating backup and restoration of an encrypted EBS
data volume using AWS Backup.

## Provisions

-   Amazon Linux EC2 instance with Systems Manager access and no inbound
    SSH rule.
-   Encrypted 2 GiB gp3 EBS data volume tagged `Backup=Enabled`.
-   AWS Backup vault, daily plan (01:00 UTC), seven-day lifecycle, and
    tag-based selection.
-   EventBridge rule for failed, aborted, or expired backup jobs,
    targeting an SNS topic.
-   SNS topic without an email subscription.

## Tested workflow

1.  Deploy infrastructure with Terraform.
2.  Verify the EC2 instance, EBS attachment, and `/data` validation
    file.
3.  Start an on-demand backup and verify its recovery point.
4.  Restore the recovery point as a new EBS volume in the instance's
    Availability Zone.
5.  Attach and mount the restored volume read-only.
6.  Compare the original and restored validation-file contents.

The restore completed successfully. Both files contained the same
validation text. Since the restored XFS filesystem had the same UUID as
the original, it was mounted alongside the original using
`-o ro,nouuid`.

**Scope:** This was a backup restoration test, not a simulated outage or
data-loss exercise. The EventBridge rule and SNS target were
configured/reviewed; no deliberate failed job was generated to test
notification delivery.

## Prerequisites

-   AWS CLI configured with permissions to create and manage the
    resources.
-   Terraform 1.6 or later.
-   AWS region `ap-south-2`.
-   Existing default VPC and subnet, as referenced by the Terraform
    configuration.

## Deploy

``` bash
terraform -chdir=terraform init
terraform -chdir=terraform fmt -check
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

Review the plan and potential AWS charges before applying.

## Verify and connect

``` bash
./scripts/verify.sh
```

``` bash
aws ssm start-session \
  --target "$(terraform -chdir=terraform output -raw instance_id)" \
  --region ap-south-2
```

See `ARTICLE.md` for backup, restore, validation, and XFS `nouuid`
details.

## Evidence

-   `evidence/results/` --- AWS CLI JSON outputs.
-   `evidence/screenshots/` --- genuine AWS Console and terminal
    screenshots.
-   `images/architecture.png` --- architecture diagram.

## Cleanup

Read `scripts/destroy.sh` before running. It deletes recovery points in
the named project vault, deletes the known restored EBS volume, and runs
`terraform destroy`. It is destructive; verify the account, region,
vault contents, and restored volume ID first.

``` bash
./scripts/destroy.sh
```

## Cost

EC2, EBS, AWS Backup storage/recovery points, and related services may
incur charges. This lab is not guaranteed to be free-tier eligible.
Clean up resources when finished.
