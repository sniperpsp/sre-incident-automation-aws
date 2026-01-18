# AWS Configuration
aws_region = "us-east-1"

# Project Configuration
project_name = "techops-sre-lab"
environment  = "production"
owner        = "SRE-Team"
cost_center  = "Engineering"

# Networking Configuration
vpc_cidr             = "10.0.0.0/16"
public_subnet_cidr   = "10.0.1.0/24"
private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
availability_zones   = ["us-east-1a", "us-east-1b", "us-east-1c"]

# EC2 Configuration
key_name              = "techops-lab-key" # CHANGE THIS to your key pair name
app_instance_type     = "t3.small"
n8n_instance_type     = "t3.medium"
grafana_instance_type = "t3.small"

# Database Configuration
incidents_table_name = "incidents"

# Monitoring Configuration
alarm_threshold          = 5
alarm_evaluation_periods = 1
alarm_period             = 300

# Lambda Configuration
lambda_timeout     = 30
lambda_memory_size = 256

# n8n Configuration
n8n_version      = "latest"
n8n_webhook_path = "/webhook/incident"

# Grafana Configuration
grafana_version        = "10.2.3"
grafana_admin_password = "ChangeMe123!" # CHANGE THIS in production

# Security Configuration
# IMPORTANT: Restrict these CIDR blocks in production
allowed_ssh_cidr     = ["0.0.0.0/0"]
allowed_grafana_cidr = ["0.0.0.0/0"]
