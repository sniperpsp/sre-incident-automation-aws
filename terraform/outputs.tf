# Networking Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = module.networking.public_subnet_id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.networking.private_subnet_ids
}

output "nat_gateway_ip" {
  description = "Elastic IP of NAT Gateway"
  value       = module.networking.nat_gateway_ip
}

# Compute Outputs
output "app_instance_id" {
  description = "ID of the application EC2 instance"
  value       = module.compute.app_instance_id
}

output "app_private_ip" {
  description = "Private IP of the application instance"
  value       = module.compute.app_private_ip
}

output "n8n_instance_id" {
  description = "ID of the n8n EC2 instance"
  value       = module.compute.n8n_instance_id
}

output "n8n_private_ip" {
  description = "Private IP of the n8n instance"
  value       = module.compute.n8n_private_ip
}

output "n8n_public_ip" {
  description = "Public IP of the n8n instance (if assigned)"
  value       = module.compute.n8n_public_ip
}

output "grafana_instance_id" {
  description = "ID of the Grafana EC2 instance"
  value       = module.compute.grafana_instance_id
}

output "grafana_private_ip" {
  description = "Private IP of the Grafana instance"
  value       = module.compute.grafana_private_ip
}

output "grafana_public_ip" {
  description = "Public IP of the Grafana instance"
  value       = module.compute.grafana_public_ip
}

# Database Outputs
output "incidents_table_name" {
  description = "Name of the DynamoDB incidents table"
  value       = module.database.incidents_table_name
}

output "incidents_table_arn" {
  description = "ARN of the DynamoDB incidents table"
  value       = module.database.incidents_table_arn
}

# Lambda Outputs
output "incident_processor_function_name" {
  description = "Name of the incident processor Lambda function"
  value       = module.lambda.incident_processor_name
}

output "incident_processor_function_arn" {
  description = "ARN of the incident processor Lambda function"
  value       = module.lambda.incident_processor_arn
}

# Monitoring Outputs
output "log_group_name" {
  description = "CloudWatch log group name"
  value       = module.monitoring.log_group_name
}

output "error_alarm_name" {
  description = "CloudWatch alarm name for errors"
  value       = module.monitoring.error_alarm_name
}

output "error_alarm_arn" {
  description = "CloudWatch alarm ARN for errors"
  value       = module.monitoring.error_alarm_arn
}

# Access Information
output "grafana_url" {
  description = "Grafana dashboard URL"
  value       = "http://${module.compute.grafana_public_ip}:3000"
}

output "n8n_url" {
  description = "n8n workflow URL"
  value       = "http://${module.compute.n8n_public_ip}:5678"
}

output "n8n_webhook_url" {
  description = "n8n webhook URL for incident processing"
  value       = "http://${module.compute.n8n_private_ip}:5678/webhook/incident"
}

# Summary Output
output "deployment_summary" {
  description = "Summary of deployed resources"
  value = {
    region              = var.aws_region
    environment         = var.environment
    vpc_id              = module.networking.vpc_id
    app_instance        = module.compute.app_instance_id
    n8n_instance        = module.compute.n8n_instance_id
    grafana_instance    = module.compute.grafana_instance_id
    incidents_table     = module.database.incidents_table_name
    lambda_function     = module.lambda.incident_processor_name
    grafana_access      = "http://${module.compute.grafana_public_ip}:3000"
    n8n_access          = "http://${module.compute.n8n_public_ip}:5678"
  }
}
