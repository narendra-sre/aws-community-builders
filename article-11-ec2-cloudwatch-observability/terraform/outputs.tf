output "instance_id" {
  value = aws_instance.monitored.id
}

output "instance_private_ip" {
  value = aws_instance.monitored.private_ip
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.system.name
}

output "dashboard_name" {
  value = aws_cloudwatch_dashboard.main.dashboard_name
}

output "sns_topic_arn" {
  value = aws_sns_topic.alarms.arn
}

output "region" {
  value = var.aws_region
}
