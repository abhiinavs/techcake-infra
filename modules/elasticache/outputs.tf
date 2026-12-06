output "cache_cluster_id" {
  description = "ElastiCache cluster identifier."
  value       = aws_elasticache_cluster.this.id
}

output "cache_endpoint" {
  description = "ElastiCache connection endpoint."
  value       = aws_elasticache_cluster.this.cache_nodes[0].address
}

output "cache_port" {
  description = "ElastiCache connection port."
  value       = aws_elasticache_cluster.this.port
}

output "cache_subnet_group_name" {
  description = "ElastiCache subnet group name."
  value       = aws_elasticache_subnet_group.this.name
}
