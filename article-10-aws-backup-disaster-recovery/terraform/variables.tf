variable "aws_region" {
  type    = string
  default = "ap-south-2"
}
variable "instance_type" {
  type    = string
  default = "t3.micro"
}
variable "data_volume_size_gb" {
  type    = number
  default = 2
}
variable "backup_retention_days" {
  type    = number
  default = 7
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 30
    error_message = "Retention must be between 1 and 30 days for this lab."
  }
}
variable "notification_email" {
  type        = string
  default     = ""
  description = "Optional email endpoint for backup failure alerts."
}
