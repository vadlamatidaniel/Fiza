output "alb_arn" {
  value = aws_lb.this.arn
}

output "alb_arn_suffix" {
  value = aws_lb.this.arn_suffix
}

output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "target_group_arn" {
  value = aws_lb_target_group.app.arn
}

output "https_enabled" {
  value = local.enable_https
}

output "app_url" {
  value = local.enable_https ? "https://${var.domain_name != "" ? var.domain_name : aws_lb.this.dns_name}" : "http://${aws_lb.this.dns_name}"
}

# Listener ARNs are exported so the ECS service can depend on them
# (the target group must be attached to a listener before the service registers targets).
output "listener_arns" {
  value = concat([aws_lb_listener.http.arn], aws_lb_listener.https[*].arn)
}
