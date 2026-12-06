output "alb_security_group_id" {
  description = "ALB security group ID."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Application security group ID."
  value       = aws_security_group.app.id
}

output "data_security_group_id" {
  description = "Database security group ID."
  value       = aws_security_group.data.id
}

output "cache_security_group_id" {
  description = "ElastiCache security group ID."
  value       = aws_security_group.cache.id
}
