variable "cluster_id" {
  description = "Unique identifier for the ElastiCache cluster."
  type        = string
}

variable "engine" {
  description = "Cache engine."
  type        = string
  default     = "redis"
}

variable "engine_version" {
  description = "Redis engine version."
  type        = string
  default     = "7.1"
}

variable "node_type" {
  description = "ElastiCache node instance type."
  type        = string
  default     = "cache.t3.micro"
}

variable "num_cache_nodes" {
  description = "Number of cache nodes."
  type        = number
  default     = 1
}

variable "port" {
  description = "Cache connection port."
  type        = number
  default     = 6379
}

variable "subnet_ids" {
  description = "Private subnet IDs for the cache subnet group."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security groups attached to the cache cluster."
  type        = list(string)
}


variable "tags" {
  description = "Tags to apply to cache resources."
  type        = map(string)
  default     = {}
}
