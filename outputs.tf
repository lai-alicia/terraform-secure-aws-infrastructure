output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs (entry tier only)"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs (app tier)"
  value       = aws_subnet.private[*].id
}

output "entry_security_group_id" {
  description = "Entry (HTTPS) security group ID"
  value       = aws_security_group.entry.id
}

output "app_security_group_id" {
  description = "App security group ID (ingress from entry SG only)"
  value       = aws_security_group.app.id
}

output "app_instance_id" {
  description = "Private app EC2 instance ID (admin via SSM Session Manager)"
  value       = aws_instance.app.id
}

output "app_private_ip" {
  description = "Private IP of the app instance (no public IP exists)"
  value       = aws_instance.app.private_ip
}

output "app_iam_role_arn" {
  description = "IAM role ARN attached to the app instance"
  value       = aws_iam_role.app.arn
}

output "app_log_group" {
  description = "CloudWatch log group for the app instance"
  value       = aws_cloudwatch_log_group.app.name
}

output "flow_log_group" {
  description = "CloudWatch log group receiving VPC flow logs"
  value       = aws_cloudwatch_log_group.flow_logs.name
}

output "dashboard_name" {
  description = "CloudWatch dashboard name"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "ssm_connect_hint" {
  description = "How to administer the instance (no SSH)"
  value       = "aws ssm start-session --target ${aws_instance.app.id} --region ${var.aws_region}"
}
