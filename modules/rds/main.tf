
resource "aws_db_subnet_group" "this" {
  name        = "${var.identifier}-subnet-group"
  description = "Private subnet group for ${var.identifier}"
  subnet_ids  = var.subnet_ids

  tags = merge(var.tags, {
    Name = "${var.identifier}-subnet-group"
  })
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.identifier}-params"
  family      = var.parameter_group_family
  description = "Custom MySQL parameter group for ${var.identifier}"

  parameter {
    name         = "slow_query_log"
    value        = "1"
    apply_method = "immediate"
  }

  tags = merge(var.tags, {
    Name = "${var.identifier}-params"
  })
}

resource "aws_db_instance" "this" {
  identifier                  = var.identifier
  snapshot_identifier         = var.snapshot_identifier
  engine                      = var.engine
  allocated_storage           = var.allocated_storage
  instance_class              = var.instance_class
  username                    = var.username
  storage_encrypted           = true
  kms_key_id                  = var.kms_key_id
  db_subnet_group_name        = aws_db_subnet_group.this.name
  vpc_security_group_ids      = var.security_group_ids
  parameter_group_name        = aws_db_parameter_group.this.name
  multi_az                    = var.multi_az
  backup_retention_period     = var.backup_retention_period
  publicly_accessible         = false
  apply_immediately           = true
  auto_minor_version_upgrade  = false
  copy_tags_to_snapshot       = true
  skip_final_snapshot         = false
  manage_master_user_password = true

  tags = merge(var.tags, {
    Name = var.identifier
  })
}
