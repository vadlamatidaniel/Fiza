locals {
  name_prefix  = "${var.project}-${var.environment}" # fiza-dev
  enable_https = var.certificate_arn != "" || (var.domain_name != "" && var.route53_zone_id != "")
}

module "networking" {
  source = "../../modules/networking"

  name_prefix          = local.name_prefix
  vpc_cidr             = var.vpc_cidr
  azs                  = var.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  nat_gateway_mode     = var.nat_gateway_mode
}

module "security" {
  source = "../../modules/security"

  name_prefix       = local.name_prefix
  vpc_id            = module.networking.vpc_id
  container_port    = var.container_port
  alb_ingress_cidrs = var.alb_ingress_cidrs
  enable_https      = local.enable_https
}

module "cloudwatch" {
  source = "../../modules/cloudwatch"

  name_prefix       = local.name_prefix
  retention_in_days = var.log_retention_days
}

module "ecr" {
  source = "../../modules/ecr"

  repository_name  = "${local.name_prefix}-backend"
  keep_last_images = var.ecr_keep_last_images
}

module "iam" {
  source = "../../modules/iam"

  name_prefix            = local.name_prefix
  ecr_repository_arn     = module.ecr.repository_arn
  log_group_arn          = module.cloudwatch.log_group_arn
  secret_arns            = values(var.app_secrets)
  secrets_kms_key_arns   = var.secrets_kms_key_arns
  enable_execute_command = var.enable_execute_command
  task_role_policy_json  = var.task_role_policy_json
}

module "alb" {
  source = "../../modules/alb"

  name_prefix           = local.name_prefix
  vpc_id                = module.networking.vpc_id
  public_subnet_ids     = module.networking.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
  container_port        = var.container_port
  health_check_path     = var.health_check_path
  health_check_matcher  = var.health_check_matcher
  certificate_arn       = var.certificate_arn
  domain_name           = var.domain_name
  route53_zone_id       = var.route53_zone_id
}

module "ecs" {
  source = "../../modules/ecs"

  name_prefix                       = local.name_prefix
  container_image                   = "${module.ecr.repository_url}:${var.image_tag}"
  container_port                    = var.container_port
  cpu                               = var.task_cpu
  memory                            = var.task_memory
  cpu_architecture                  = var.cpu_architecture
  environment                       = var.app_environment
  secrets                           = var.app_secrets
  container_health_check_command    = var.container_health_check_command
  execution_role_arn                = module.iam.execution_role_arn
  task_role_arn                     = module.iam.task_role_arn
  log_group_name                    = module.cloudwatch.log_group_name
  private_subnet_ids                = module.networking.private_subnet_ids
  ecs_security_group_id             = module.security.ecs_security_group_id
  target_group_arn                  = module.alb.target_group_arn
  listener_arns                     = module.alb.listener_arns
  desired_count                     = var.desired_count
  health_check_grace_period_seconds = var.health_check_grace_period_seconds
  enable_execute_command            = var.enable_execute_command
}
