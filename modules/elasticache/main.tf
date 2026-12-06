resource "aws_elasticache_subnet_group" "this" {
  name        = "${var.cluster_id}-subnet-group"
  description = "Private subnet group for ${var.cluster_id}"
  subnet_ids  = var.subnet_ids

  tags = merge(var.tags, {
    Name = "${var.cluster_id}-subnet-group"
  })
}

resource "aws_elasticache_cluster" "this" {
  cluster_id         = var.cluster_id
  engine             = var.engine
  engine_version     = var.engine_version
  node_type          = var.node_type
  num_cache_nodes    = var.num_cache_nodes
  port               = var.port
  subnet_group_name  = aws_elasticache_subnet_group.this.name
  security_group_ids = var.security_group_ids

  tags = merge(var.tags, {
    Name = var.cluster_id
  })
}
