output "app_instance_id" {
  description = "ID of the application instance"
  value       = aws_instance.app.id
}

output "app_private_ip" {
  description = "Private IP of the application instance"
  value       = aws_instance.app.private_ip
}

output "n8n_instance_id" {
  description = "ID of the n8n instance"
  value       = aws_instance.n8n.id
}

output "n8n_private_ip" {
  description = "Private IP of the n8n instance"
  value       = aws_instance.n8n.private_ip
}

output "n8n_public_ip" {
  description = "Public IP of the n8n instance"
  value       = aws_eip.n8n.public_ip
}

output "grafana_instance_id" {
  description = "ID of the Grafana instance"
  value       = aws_instance.grafana.id
}

output "grafana_private_ip" {
  description = "Private IP of the Grafana instance"
  value       = aws_instance.grafana.private_ip
}

output "grafana_public_ip" {
  description = "Public IP of the Grafana instance"
  value       = aws_instance.grafana.public_ip
}

output "ec2_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2_role.arn
}

output "ec2_instance_profile_arn" {
  description = "ARN of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2_profile.arn
}
