
variable "identifier" {
  description = "Identifier for the RDS instance."
  type        = string
}

variable "snapshot_identifier" {
  description = "Optional RDS snapshot to restore. Null creates a new database."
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

variable "engine_version" {
  description = "MySQL engine version."
  type        = string
  default     = "8.4"
}

variable "db_name" {
  description = "Initial database name."
  type        = string
  default     = "techcake"
}

variable "username" {
  description = "Master database username."
  type        = string
  default     = "techcake_admin"
}

variable "password" {
  description = "Master database password."
  type        = string
  sensitive   = true
}

variable "tags" {
  description = "Tags to apply to RDS resources."
  type        = map(string)
  default     = {}
}
