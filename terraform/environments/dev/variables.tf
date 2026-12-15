# ---------------- General ----------------
variable "aws_region" {
  type = string
}

variable "allowed_account_ids" {
  description = "AWS account ID(s) this environment may be applied to (safety guard, not a secret)."
  type        = list(string)
}

variable "project" {
  type    = string
  default = "fiza"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "extra_tags" {
  description = "Additional tags, e.g. CostCenter, Owner."
  type        = map(string)
  default     = {}
}

# ---------------- Networking ----------------
variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "azs" {
  description = "Two AZs in aws_region, e.g. [\"us-east-1a\", \"us-east-1b\"]."
  type        = list(string)
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.0.0/24", "10.20.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "nat_gateway_mode" {
  description = "single | per_az | none. See docs/DEPLOYMENT.md cost section."
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "per_az", "none"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be single, per_az or none."
  }
}

variable "alb_ingress_cidrs" {
  description = "Who can reach the ALB. 0.0.0.0/0 = public."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# ---------------- Application (MUST come from the repo) ----------------
variable "image_tag" {
  description = "Unique image tag pushed to ECR (e.g. 3f9c2ab-20261215T1030Z). Never `latest`."
  type        = string
  validation {
    condition     = var.image_tag != "latest" && length(var.image_tag) > 0
    error_message = "Use a unique, immutable image tag - not `latest`."
  }
}

variable "container_port" {
  description = "Port the app binds to on 0.0.0.0 inside the container (from Dockerfile/startup command)."
  type        = number
}

variable "health_check_path" {
  description = "Lightweight endpoint that returns 2xx without hitting external dependencies."
  type        = string
}

variable "health_check_matcher" {
  type    = string
  default = "200"
}

variable "health_check_grace_period_seconds" {
  type    = number
  default = 60
}

variable "task_cpu" {
  type    = number
  default = 256
}

variable "task_memory" {
  type    = number
  default = 512
}

variable "cpu_architecture" {
  type    = string
  default = "X86_64"
}

variable "desired_count" {
  type    = number
  default = 1
}

variable "app_environment" {
  description = "Non-secret env vars for the container (e.g. the CORS allow-list variable the app reads)."
  type        = map(string)
  default     = {}
}

variable "app_secrets" {
  description = "NAME => Secrets Manager/SSM ARN. Create the secrets out-of-band; never put values in tfvars."
  type        = map(string)
  default     = {}
}

variable "secrets_kms_key_arns" {
  type    = list(string)
  default = []
}

variable "container_health_check_command" {
  type    = list(string)
  default = []
}

variable "task_role_policy_json" {
  description = "Extra IAM permissions for the app itself. Leave empty unless the code calls AWS APIs."
  type        = string
  default     = ""
}

variable "enable_execute_command" {
  type    = bool
  default = false
}

# ---------------- Logs / registry ----------------
variable "log_retention_days" {
  type    = number
  default = 14
}

variable "ecr_keep_last_images" {
  type    = number
  default = 10
}

# ---------------- HTTPS (optional) ----------------
variable "certificate_arn" {
  type    = string
  default = ""
}

variable "domain_name" {
  type    = string
  default = ""
}

variable "route53_zone_id" {
  type    = string
  default = ""
}
