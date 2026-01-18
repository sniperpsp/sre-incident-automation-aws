output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = aws_subnet.private[*].id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway"
  value       = aws_nat_gateway.main.id
}

output "nat_gateway_ip" {
  description = "Elastic IP of NAT Gateway"
  value       = aws_eip.nat.public_ip
}

output "app_sg_id" {
  description = "Security group ID for application"
  value       = aws_security_group.app.id
}

output "n8n_sg_id" {
  description = "Security group ID for n8n"
  value       = aws_security_group.n8n.id
}

output "grafana_sg_id" {
  description = "Security group ID for Grafana"
  value       = aws_security_group.grafana.id
}

output "lambda_sg_id" {
  description = "Security group ID for Lambda"
  value       = aws_security_group.lambda.id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}
