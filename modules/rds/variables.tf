variable "identifier" {
  description = "Identifier for the restored RDS instance."
  type        = string
}

variable "snapshot_identifier" {
  description = "Identifier of the RDS snapshot to restore, if available."
  type        = string
  default     = null
}

variable "instance_class" {
  description = "RDS DB instance class."
  type        = string
  default     = "db.t3.micro"
}

variable "subnet_ids" {
  description = "Private subnet IDs for the DB subnet group."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security groups attached to the database."
  type        = list(string)
}

variable "multi_az" {
  description = "Whether to deploy the database across multiple Availability Zones."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups."
  type        = number
  default     = 7
}

variable "parameter_group_family" {
  description = "Parameter group family matching the database engine version."
  type        = string
  default     = "mysql8.4"
}

variable "tags" {
  description = "Tags to apply to RDS resources."
  type        = map(string)
  default     = {}
}

variable "engine" {
  description = "Database engine."
  type        = string
  default     = "mysql"
}

variable "allocated_storage" {
  description = "Allocated database storage in GB."
  type        = number
  default     = 20
}

variable "username" {
  description = "Master username for the database."
  type        = string
  default     = "admin"
}

variable "kms_key_id" {
  description = "KMS key ID or ARN for RDS storage encryption."
  type        = string
  default     = null
}
