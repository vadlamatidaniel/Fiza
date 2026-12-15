variable "name_prefix" {
  type = string
}

variable "container_name" {
  type    = string
  default = "backend"
}

variable "container_image" {
  description = "Full image URI with a UNIQUE tag (repo_url:gitsha-timestamp). Used only for the Terraform-managed baseline revision; day-to-day deploys register new revisions via scripts/03-deploy.sh."
  type        = string
}

variable "container_port" {
  type = number
}

variable "cpu" {
  description = "Fargate task CPU units (256 = 0.25 vCPU)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Fargate task memory MiB (must be a valid pair with cpu)."
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "X86_64 or ARM64 (Graviton is ~20% cheaper but the image must be built for linux/arm64)."
  type        = string
  default     = "X86_64"
  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "environment" {
  description = "NON-secret environment variables for the container (e.g. allowed CORS origins). Never put secrets here - they are visible in the task definition."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Secret env vars: NAME => Secrets Manager or SSM parameter ARN. Values are injected at start and never stored in Terraform state or the task definition."
  type        = map(string)
  default     = {}
}

variable "container_health_check_command" {
  description = "Optional in-container health check, e.g. [\"CMD-SHELL\", \"curl -fsS http://localhost:PORT/health || exit 1\"]. Requires the tool to exist in the image. Empty = rely on ALB health checks."
  type        = list(string)
  default     = []
}

variable "readonly_root_filesystem" {
  description = "Hardening. Only enable after confirming the app does not write to its filesystem."
  type        = bool
  default     = false
}

variable "execution_role_arn" {
  type = string
}

variable "task_role_arn" {
  type = string
}

variable "log_group_name" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "ecs_security_group_id" {
  type = string
}

variable "target_group_arn" {
  type = string
}

variable "listener_arns" {
  description = "Only used to order creation after the ALB listeners exist."
  type        = list(string)
}

variable "desired_count" {
  type    = number
  default = 1
}

variable "health_check_grace_period_seconds" {
  description = "Time ECS ignores failing ALB health checks after a task starts (app boot time)."
  type        = number
  default     = 60
}

variable "enable_execute_command" {
  type    = bool
  default = false
}

variable "enable_container_insights" {
  description = "Container Insights adds custom-metric charges; off for dev."
  type        = bool
  default     = false
}
