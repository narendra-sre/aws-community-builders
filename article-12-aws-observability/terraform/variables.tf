variable "aws_region" {
  description = "AWS region for the demonstration."
  type        = string
  default     = "ap-south-2"
}

variable "project_name" {
  description = "Short project identifier used in resource names."
  type        = string
  default     = "article-12-observability"
}

variable "lambda_log_retention_days" {
  description = "Retention period for the Lambda log group."
  type        = number
  default     = 7
}

variable "api_log_retention_days" {
  description = "Retention period for the API Gateway access log group."
  type        = number
  default     = 7
}
