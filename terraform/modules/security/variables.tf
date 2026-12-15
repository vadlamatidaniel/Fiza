variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "container_port" {
  description = "Port the application listens on inside the container."
  type        = number
}

variable "alb_ingress_cidrs" {
  description = "CIDRs allowed to reach the ALB on 80/443. Public app => 0.0.0.0/0; restrict to office/VPN ranges to keep dev private."
  type        = list(string)
}

variable "enable_https" {
  type = bool
}
