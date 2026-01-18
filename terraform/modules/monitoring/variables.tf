variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "log_group_name" {
  description = "CloudWatch log group name"
  type        = string
}

variable "app_instance_id" {
  description = "Application EC2 instance ID"
  type        = string
}

variable "lambda_function_arn" {
  description = "Lambda function ARN for alarm actions"
  type        = string
}

variable "alarm_threshold" {
  description = "Alarm threshold for error count"
  type        = number
}

variable "alarm_evaluation_periods" {
  description = "Number of periods to evaluate"
  type        = number
}

variable "alarm_period" {
  description = "Period in seconds for alarm evaluation"
  type        = number
}
