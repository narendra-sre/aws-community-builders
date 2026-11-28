resource "aws_security_group" "app" {
  name        = "article-10-backup-app-sg"
  description = "No inbound rules; outbound connectivity for SSM."
  vpc_id      = data.aws_vpc.default.id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_role" "ec2_ssm" {
  name = "article-10-ec2-ssm-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}
resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_iam_instance_profile" "ec2" {
  name = "article-10-ec2-profile"
  role = aws_iam_role.ec2_ssm.name
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = true
  root_block_device { encrypted = true }
  user_data  = <<-EOF
    #!/bin/bash
    set -eux
    dnf install -y xfsprogs
    DEVICE=""
    for i in $(seq 1 60); do
      if [ -b /dev/nvme1n1 ]; then DEVICE=/dev/nvme1n1; break; fi
      if [ -b /dev/xvdf ]; then DEVICE=/dev/xvdf; break; fi
      sleep 2
    done
    if [ -n "$DEVICE" ]; then
      mkfs -t xfs "$DEVICE"
      mkdir -p /data
      UUID=$(blkid -s UUID -o value "$DEVICE")
      echo "UUID=$UUID /data xfs defaults,nofail 0 2" >> /etc/fstab
      mount -a
      echo "Article 10 backup validation file" > /data/backup-validation.txt
      date -u >> /data/backup-validation.txt
    fi
  EOF
  tags       = { Name = "article-10-backup-demo-ec2" }
  depends_on = [aws_iam_role_policy_attachment.ec2_ssm]
}

resource "aws_ebs_volume" "data" {
  availability_zone = aws_instance.app.availability_zone
  size              = var.data_volume_size_gb
  type              = "gp3"
  encrypted         = true
  tags = {
    Name   = "article-10-backup-demo-data"
    Backup = "Enabled"
  }
}
resource "aws_volume_attachment" "data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data.id
  instance_id = aws_instance.app.id
}

resource "aws_backup_vault" "main" {
  name = "article-10-backup-vault"
}
resource "aws_iam_role" "backup" {
  name = "article-10-aws-backup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}
resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}
resource "aws_backup_plan" "daily" {
  name = "article-10-daily-ebs-backup"
  rule {
    rule_name         = "daily-ebs-backup"
    target_vault_name = aws_backup_vault.main.name
    schedule          = "cron(0 1 * * ? *)"
    lifecycle { delete_after = var.backup_retention_days }
  }
}
resource "aws_backup_selection" "tagged_ebs" {
  name         = "article-10-tagged-ebs-selection"
  plan_id      = aws_backup_plan.daily.id
  iam_role_arn = aws_iam_role.backup.arn
  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Backup"
    value = "Enabled"
  }
  depends_on = [aws_iam_role_policy_attachment.backup]
}

resource "aws_sns_topic" "alerts" {
  name = "article-10-backup-alerts"
}
resource "aws_sns_topic_subscription" "email" {
  count     = var.notification_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.notification_email
}
resource "aws_cloudwatch_event_rule" "failed_backup" {
  name = "article-10-backup-job-failed"
  event_pattern = jsonencode({
    source        = ["aws.backup"]
    "detail-type" = ["Backup Job State Change"]
    detail        = { state = ["FAILED", "ABORTED", "EXPIRED"] }
  })
}
resource "aws_cloudwatch_event_target" "sns" {
  rule      = aws_cloudwatch_event_rule.failed_backup.name
  target_id = "BackupFailureSNS"
  arn       = aws_sns_topic.alerts.arn
}
resource "aws_sns_topic_policy" "eventbridge" {
  arn = aws_sns_topic.alerts.arn
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowEventBridgePublish"
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = aws_sns_topic.alerts.arn
      Condition = { ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.failed_backup.arn } }
    }]
  })
}
