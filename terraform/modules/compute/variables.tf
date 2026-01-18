variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs"
  type        = list(string)
}

variable "app_sg_id" {
  description = "Security group ID for application"
  type        = string
}

variable "n8n_sg_id" {
  description = "Security group ID for n8n"
  type        = string
}

variable "grafana_sg_id" {
  description = "Security group ID for Grafana"
  type        = string
}

variable "key_name" {
  description = "EC2 key pair name"
  type        = string
}

variable "app_instance_type" {
  description = "Instance type for application server"
  type        = string
}

variable "n8n_instance_type" {
  description = "Instance type for n8n server"
  type        = string
}

variable "grafana_instance_type" {
  description = "Instance type for Grafana server"
  type        = string
}

variable "dynamodb_table_name" {
  description = "DynamoDB table name for incidents"
  type        = string
}
