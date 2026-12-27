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
# Task 5 Part A — throwaway hardening lab instance (temporary, destroy after Part A)
data "aws_ami" "almalinux9" {
  most_recent = true
  owners      = ["764336703387"] # AlmaLinux official

  filter {
    name   = "name"
    values = ["AlmaLinux OS 9*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_key_pair" "hardening_lab" {
  key_name   = "techcake-dev-hardening-lab"
  public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG95ba82kXy0Lr50akX1R3LirXXCdI4prKRU2qYKH97q crazy@herbie"

  tags = merge(local.common_tags, {
    Name = "techcake-dev-hardening-lab"
  })
}

# trivy:ignore:AVD-AWS-0104 — Temporary Part A lab instance. Egress is port-restricted (HTTP 80, HTTPS 443, DNS 53, NTP 123) because the instance needs public egress on those ports for dnf updates from public mirrors, DNS and NTP. No other egress is allowed. Destroyed after Part A.
resource "aws_security_group" "hardening_lab" {
  name        = "techcake-dev-hardening-lab-sg"
  description = "Task 5 Part A lab: SSH only from the student's IP."
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "SSH from student IP only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["223.188.164.203/32"]
  }

  egress {
    description = "HTTP outbound"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTPS outbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS outbound"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "NTP outbound"
    from_port   = 123
    to_port     = 123
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "techcake-dev-hardening-lab-sg"
  })
}

resource "aws_instance" "hardening_lab" {
  ami                         = data.aws_ami.almalinux9.id
  instance_type               = "t3.micro"
  subnet_id                   = module.vpc.public_subnet_ids[0]
  vpc_security_group_ids      = [aws_security_group.hardening_lab.id]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.hardening_lab.key_name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true
  }

  tags = merge(local.common_tags, {
    Name      = "techcake-dev-hardening-lab"
    Role      = "hardening-lab"
    Temporary = "true"
  })
}
