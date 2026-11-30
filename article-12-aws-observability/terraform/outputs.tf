output "api_invoke_url" {
  description = "Invoke URL for the deployed API."
  value       = "https://${aws_api_gateway_rest_api.api.id}.execute-api.${var.aws_region}.amazonaws.com/${aws_api_gateway_stage.stage.stage_name}/"
}

output "lambda_function_name" {
  value = aws_lambda_function.app.function_name
}

output "lambda_log_group" {
  value = aws_cloudwatch_log_group.lambda.name
}

output "api_access_log_group" {
  value = aws_cloudwatch_log_group.api_access.name
}

output "cloudwatch_dashboard_name" {
  value = aws_cloudwatch_dashboard.observability.dashboard_name
}

output "cloudtrail_name" {
  value = aws_cloudtrail.trail.name
}

output "cloudtrail_bucket_name" {
  value = aws_s3_bucket.cloudtrail.bucket
}
