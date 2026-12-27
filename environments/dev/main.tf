resource "aws_budgets_budget" "monthly_cost" {
  name              = "techcake-monthly-budget"
  budget_type       = "COST"
  limit_amount      = "40"
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = "2026-12-01_00:00"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.notification_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.notification_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.notification_email]
  }
}

locals {
  common_tags = {
    Project     = "techcake"
    Environment = var.environment_name
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name                 = "techcake-${var.environment_name}"
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  enable_nat_gateway   = var.enable_nat_gateway
  tags                 = local.common_tags
}

module "security_groups" {
  source = "../../modules/security_groups"

  name     = "techcake-${var.environment_name}"
  vpc_id   = module.vpc.vpc_id
  vpc_cidr = var.vpc_cidr
  tags     = local.common_tags
}

module "rds" {
  source = "../../modules/rds"

  identifier              = "techcake-${var.environment_name}-db"
  snapshot_identifier     = var.snapshot_identifier
  instance_class          = var.db_instance_class
  backup_retention_period = 0
  kms_key_id              = "arn:aws:kms:ap-south-1:507806456392:key/aca316f4-429c-459a-acf0-d86cc66d4579"
  subnet_ids              = module.vpc.private_subnet_ids
  security_group_ids      = [module.security_groups.data_security_group_id]
  multi_az                = var.multi_az

  tags = local.common_tags
}

module "elasticache" {
  source = "../../modules/elasticache"

  cluster_id         = "techcake-${var.environment_name}-cache"
  node_type          = var.cache_node_type
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.cache_security_group_id]

  tags = local.common_tags
}
