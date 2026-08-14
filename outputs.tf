output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer."
  value       = aws_lb.app.dns_name
}

output "application_url" {
  description = "Application URL."
  value       = "http://${aws_lb.app.dns_name}"
}

output "target_group_arn" {
  description = "ARN of the Application Load Balancer target group."
  value       = aws_lb_target_group.app.arn
}

output "target_group_name" {
  description = "Name of the Application Load Balancer target group."
  value       = aws_lb_target_group.app.name
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group."
  value       = aws_autoscaling_group.app.name
}

output "launch_template_id" {
  description = "ID of the EC2 Launch Template."
  value       = aws_launch_template.app.id
}

output "alb_security_group_id" {
  description = "Security Group ID for the Application Load Balancer."
  value       = aws_security_group.alb.id
}

output "ec2_security_group_id" {
  description = "Security Group ID for the EC2 instances."
  value       = aws_security_group.ec2.id
}

output "default_vpc_id" {
  description = "Default VPC used by this project."
  value       = data.aws_default_vpc.default.id
}

output "default_subnet_ids" {
  description = "Default subnet IDs used by the ALB and Auto Scaling Group."
  value       = data.aws_subnets.default.ids
}
