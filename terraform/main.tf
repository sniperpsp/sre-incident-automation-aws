terraform {
  required_version = ">= 1.6.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  backend "s3" {
    # Configure your S3 backend here
    # bucket         = "your-terraform-state-bucket"
    # key            = "techops-lab/terraform.tfstate"
    # region         = "us-east-1"
    # encrypt        = true
    # dynamodb_table = "terraform-state-lock"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Owner       = var.owner
      CostCenter  = var.cost_center
    }
  }
}

# Data sources
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Networking Module
module "networking" {
  source = "./modules/networking"

  project_name = var.project_name
  environment  = var.environment
  vpc_cidr     = var.vpc_cidr
  
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidrs = var.private_subnet_cidrs
  
  availability_zones = var.availability_zones
}

# Database Module (DynamoDB)
module "database" {
  source = "./modules/database"

  project_name = var.project_name
  environment  = var.environment
  
  incidents_table_name = var.incidents_table_name
}

# Lambda Module
module "lambda" {
  source = "./modules/lambda"

  project_name = var.project_name
  environment  = var.environment
  
  lambda_source_dir = "${path.root}/../lambda/incident_processor"
  
  n8n_webhook_url = "http://${module.compute.n8n_private_ip}:5678/webhook/incident"
  
  vpc_id              = module.networking.vpc_id
  lambda_subnet_ids   = module.networking.private_subnet_ids
  lambda_sg_id        = module.networking.lambda_sg_id
  
  dynamodb_table_arn = module.database.incidents_table_arn
  
  depends_on = [module.compute]
}

# Compute Module (EC2 instances)
module "compute" {
  source = "./modules/compute"

  project_name = var.project_name
  environment  = var.environment
  
  vpc_id                = module.networking.vpc_id
  public_subnet_id      = module.networking.public_subnet_id
  private_subnet_ids    = module.networking.private_subnet_ids
  
  app_sg_id     = module.networking.app_sg_id
  n8n_sg_id     = module.networking.n8n_sg_id
  grafana_sg_id = module.networking.grafana_sg_id
  
  key_name = var.key_name
  
  app_instance_type     = var.app_instance_type
  n8n_instance_type     = var.n8n_instance_type
  grafana_instance_type = var.grafana_instance_type
  
  dynamodb_table_name = module.database.incidents_table_name
  
  depends_on = [module.networking, module.database]
}

# Monitoring Module (CloudWatch)
module "monitoring" {
  source = "./modules/monitoring"

  project_name = var.project_name
  environment  = var.environment
  
  log_group_name = "/aws/ec2/${var.project_name}-app"
  
  app_instance_id = module.compute.app_instance_id
  
  lambda_function_arn = module.lambda.incident_processor_arn
  
  alarm_threshold         = var.alarm_threshold
  alarm_evaluation_periods = var.alarm_evaluation_periods
  alarm_period            = var.alarm_period
  
  depends_on = [module.compute, module.lambda]
}
