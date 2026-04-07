terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # TODO: replace with your own bucket. See README "Quick start" step 3.
  backend "s3" {
    bucket       = "myapp-tfstate-CHANGEME"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = "myapp"
    }
  }
}

locals {
  name = "myapp"
}

################################################################################
# Networking — security groups in default VPC
################################################################################

module "networking" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/networking-default-vpc?ref=v1"

  name_prefix = local.name

  web_ingress = [
    { description = "App", port = 3000 },
  ]
}

################################################################################
# ECR repository
################################################################################

module "ecr" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/ecr?ref=v1"

  name = local.name
}

################################################################################
# RDS PostgreSQL
################################################################################

module "rds" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/rds-postgres?ref=v1"

  identifier  = local.name
  db_name     = var.db_name
  db_username = var.db_username

  subnet_ids         = module.networking.subnet_ids
  security_group_ids = [module.networking.rds_security_group_id]
}

################################################################################
# ECS — cluster + service
################################################################################

module "ecs_cluster" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/ecs-cluster-ec2?ref=v1"

  cluster_name       = local.name
  subnet_ids         = module.networking.subnet_ids
  security_group_ids = [module.networking.web_security_group_id]
}

module "ecs_service" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/ecs-service-ec2?ref=v1"

  service_name       = local.name
  cluster_id         = module.ecs_cluster.cluster_id
  ecr_repository_url = module.ecr.repository_url
  container_port     = 3000

  environment = [
    { name = "NODE_ENV", value = "production" },
    { name = "PORT", value = "3000" },
    { name = "DB_HOST", value = module.rds.db_host },
    { name = "DB_PORT", value = module.rds.db_port },
    { name = "DB_NAME", value = var.db_name },
    { name = "DB_USERNAME", value = var.db_username },
  ]

  secrets = [
    {
      name      = "DB_PASSWORD"
      valueFrom = "${module.rds.master_user_secret_arn}:password::"
    },
  ]

  execution_role_secretsmanager_arns = [module.rds.master_user_secret_arn]
}

################################################################################
# Monitoring (SNS topic + alarms)
################################################################################

module "monitoring" {
  source = "git::https://github.com/khan-fluent/terraform-modules.git//modules/monitoring-baseline?ref=v1"

  name_prefix            = local.name
  alert_email            = var.alert_email
  ecs_cluster_name       = module.ecs_cluster.cluster_name
  ecs_service_name       = module.ecs_service.service_name
  rds_instance_id        = module.rds.db_instance_id
  autoscaling_group_name = module.ecs_cluster.autoscaling_group_name
  ec2_instance_id        = data.aws_instances.ecs.ids[0]
}

data "aws_instances" "ecs" {
  filter {
    name   = "tag:Name"
    values = ["${local.name}-ecs-instance"]
  }

  filter {
    name   = "instance-state-name"
    values = ["running"]
  }

  depends_on = [module.ecs_cluster]
}
