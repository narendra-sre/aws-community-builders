variable "aws_region" {
  description = "AWS region for the lab."
  type        = string
  default     = "ap-south-2"
}

variable "instance_type" {
  description = "EC2 instance type for the monitored Linux host."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size_gb" {
  description = "Encrypted root EBS volume size."
  type        = number
  default     = 8
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days."
  type        = number
  default     = 7
}

variable "cpu_alarm_threshold" {
  description = "CPU utilization alarm threshold percentage."
  type        = number
  default     = 70
}

variable "memory_alarm_threshold" {
  description = "Memory used percentage alarm threshold."
  type        = number
  default     = 80
}

variable "disk_alarm_threshold" {
  description = "Root filesystem used percentage alarm threshold."
  type        = number
  default     = 80
}
