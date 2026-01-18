variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "lambda_source_dir" {
  description = "Directory containing Lambda function source code"
  type        = string
}

variable "n8n_webhook_url" {
  description = "n8n webhook URL for incident processing"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for Lambda"
  type        = string
}

variable "lambda_subnet_ids" {
  description = "Subnet IDs for Lambda"
  type        = list(string)
}

variable "lambda_sg_id" {
  description = "Security group ID for Lambda"
  type        = string
}

variable "dynamodb_table_arn" {
  description = "ARN of the DynamoDB incidents table"
  type        = string
}
