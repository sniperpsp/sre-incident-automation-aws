variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "incidents_table_name" {
  description = "Name of the DynamoDB table for incidents"
  type        = string
}
