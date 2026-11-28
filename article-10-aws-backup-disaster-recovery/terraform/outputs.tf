output "region" { value = var.aws_region }
output "instance_id" { value = aws_instance.app.id }
output "data_volume_id" { value = aws_ebs_volume.data.id }
output "backup_vault_name" { value = aws_backup_vault.main.name }
output "backup_plan_id" { value = aws_backup_plan.daily.id }
output "sns_topic_arn" { value = aws_sns_topic.alerts.arn }
