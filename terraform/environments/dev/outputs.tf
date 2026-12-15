output "app_url" {
  value = module.alb.app_url
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "ecs_cluster_name" {
  value = module.ecs.cluster_name
}

output "ecs_service_name" {
  value = module.ecs.service_name
}

output "task_definition_family" {
  value = module.ecs.task_definition_family
}

output "container_name" {
  value = module.ecs.container_name
}

output "log_group_name" {
  value = module.cloudwatch.log_group_name
}

output "target_group_arn" {
  value = module.alb.target_group_arn
}

output "nat_public_ips" {
  value = module.networking.nat_public_ips
}

output "execution_role_arn" {
  value = module.iam.execution_role_arn
}

output "task_role_arn" {
  value = module.iam.task_role_arn
}
