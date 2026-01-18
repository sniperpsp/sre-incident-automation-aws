# General Variables
variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "techops-sre-lab"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "production"
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "SRE-Team"
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "Engineering"
}

# Networking Variables
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
}

variable "availability_zones" {
  description = "Availability zones to use"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

# Compute Variables
variable "key_name" {
  description = "EC2 key pair name for SSH access"
  type        = string
  default     = "techops-lab-key"
}

variable "app_instance_type" {
  description = "Instance type for application server"
  type        = string
  default     = "t3.small"
}

variable "n8n_instance_type" {
  description = "Instance type for n8n server"
  type        = string
  default     = "t3.medium"
}

variable "grafana_instance_type" {
  description = "Instance type for Grafana server"
  type        = string
  default     = "t3.small"
}

# Database Variables
variable "incidents_table_name" {
  description = "DynamoDB table name for incidents"
  type        = string
  default     = "incidents"
}

# Monitoring Variables
variable "alarm_threshold" {
  description = "CloudWatch alarm threshold for error count"
  type        = number
  default     = 5
}

variable "alarm_evaluation_periods" {
  description = "Number of periods to evaluate for alarm"
  type        = number
  default     = 1
}

variable "alarm_period" {
  description = "Period in seconds for alarm evaluation"
  type        = number
  default     = 300
}

# Lambda Variables
variable "lambda_timeout" {
  description = "Lambda function timeout in seconds"
  type        = number
  default     = 30
}

variable "lambda_memory_size" {
  description = "Lambda function memory size in MB"
  type        = number
  default     = 256
}

# n8n Variables
variable "n8n_version" {
  description = "n8n Docker image version"
  type        = string
  default     = "latest"
}

variable "n8n_webhook_path" {
  description = "n8n webhook path for incident processing"
  type        = string
  default     = "/webhook/incident"
}

# Grafana Variables
variable "grafana_admin_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
  default     = "ChangeMe123!"
}

variable "grafana_version" {
  description = "Grafana version to install"
  type        = string
  default     = "10.2.3"
}

# Allowed IP ranges for access
variable "allowed_ssh_cidr" {
  description = "CIDR blocks allowed for SSH access"
  type        = list(string)
  default     = ["0.0.0.0/0"] # CHANGE THIS IN PRODUCTION
}

variable "allowed_grafana_cidr" {
  description = "CIDR blocks allowed for Grafana access"
  type        = list(string)
  default     = ["0.0.0.0/0"] # CHANGE THIS IN PRODUCTION
}
