variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "container_port" {
  type = number
}

variable "health_check_path" {
  description = "HTTP path the app answers with 2xx when healthy. Must come from the app code."
  type        = string
}

variable "health_check_matcher" {
  type    = string
  default = "200"
}

variable "health_check_interval" {
  type    = number
  default = 30
}

variable "health_check_timeout" {
  type    = number
  default = 5
}

variable "healthy_threshold" {
  type    = number
  default = 2
}

variable "unhealthy_threshold" {
  type    = number
  default = 3
}

variable "deregistration_delay" {
  description = "Seconds to drain in-flight requests during deploys. Low value = faster dev deploys."
  type        = number
  default     = 30
}

variable "idle_timeout" {
  description = "Seconds. Raise if the analysis endpoints run long requests."
  type        = number
  default     = 60
}

variable "enable_deletion_protection" {
  type    = bool
  default = false
}

# ---- HTTPS (all optional) ----
variable "certificate_arn" {
  description = "Existing ACM certificate ARN (same region as the ALB). Takes precedence over domain_name."
  type        = string
  default     = ""
}

variable "domain_name" {
  description = "Custom domain (e.g. fiza-api-dev.example.com). With route53_zone_id set, an ACM cert is created + DNS-validated and an alias record is created."
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  description = "Public Route 53 hosted zone ID that owns domain_name."
  type        = string
  default     = ""
}

variable "ssl_policy" {
  type    = string
  default = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}
