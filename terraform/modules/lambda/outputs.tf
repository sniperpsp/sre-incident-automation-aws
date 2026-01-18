output "incident_processor_arn" {
  description = "ARN of the incident processor Lambda function"
  value       = aws_lambda_function.incident_processor.arn
}

output "incident_processor_name" {
  description = "Name of the incident processor Lambda function"
  value       = aws_lambda_function.incident_processor.function_name
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for alarms"
  value       = aws_sns_topic.alarms.arn
}

output "lambda_role_arn" {
  description = "ARN of the Lambda IAM role"
  value       = aws_iam_role.lambda_role.arn
}
