output "log_group_name" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.app_logs.name
}

output "log_group_arn" {
  description = "CloudWatch log group ARN"
  value       = aws_cloudwatch_log_group.app_logs.arn
}

output "error_alarm_name" {
  description = "Error rate alarm name"
  value       = aws_cloudwatch_metric_alarm.error_rate.alarm_name
}

output "error_alarm_arn" {
  description = "Error rate alarm ARN"
  value       = aws_cloudwatch_metric_alarm.error_rate.arn
}

output "warning_alarm_name" {
  description = "Warning rate alarm name"
  value       = aws_cloudwatch_metric_alarm.warning_rate.alarm_name
}

output "dashboard_name" {
  description = "CloudWatch dashboard name"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}
