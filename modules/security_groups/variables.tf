variable "name" {
  description = "Name prefix for security groups."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where security groups will be created."
  type        = string
}

variable "alb_port" {
  description = "Port exposed by the Application Load Balancer."
  type        = number
  default     = 80
}

variable "app_port" {
  description = "Application port."
  type        = number
  default     = 8080
}

variable "database_port" {
  description = "Database port."
  type        = number
  default     = 3306
}

variable "cache_port" {
  description = "ElastiCache connection port."
  type        = number
  default     = 6379
}

variable "tags" {
  description = "Tags to apply to security groups."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC."
  type        = string
}
