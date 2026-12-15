resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${var.name_prefix}/backend"
  retention_in_days = var.retention_in_days
  kms_key_id        = var.kms_key_arn
}
