output "incidents_table_name" {
  description = "Name of the DynamoDB incidents table"
  value       = aws_dynamodb_table.incidents.name
}

output "incidents_table_arn" {
  description = "ARN of the DynamoDB incidents table"
  value       = aws_dynamodb_table.incidents.arn
}

output "incidents_table_id" {
  description = "ID of the DynamoDB incidents table"
  value       = aws_dynamodb_table.incidents.id
}

output "incidents_table_stream_arn" {
  description = "ARN of the DynamoDB incidents table stream"
  value       = aws_dynamodb_table.incidents.stream_arn
}
