variable "name_prefix" {
  description = "Prefix for resource names, e.g. fiza-dev."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
}

variable "azs" {
  description = "Exactly two Availability Zones."
  type        = list(string)
  validation {
    condition     = length(var.azs) == 2
    error_message = "Provide exactly two Availability Zones."
  }
}

variable "public_subnet_cidrs" {
  description = "One public subnet CIDR per AZ (ALB + NAT)."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "One private subnet CIDR per AZ (ECS tasks)."
  type        = list(string)
}

variable "nat_gateway_mode" {
  description = "\"single\" = one NAT for both AZs (dev, cheaper, AZ-failure risk); \"per_az\" = one NAT per AZ (prod HA); \"none\" = no NAT (private tasks then need VPC interface endpoints and cannot reach the internet)."
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "per_az", "none"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be single, per_az or none."
  }
}

variable "enable_s3_gateway_endpoint" {
  description = "Free S3 gateway endpoint. ECR image layers are served from S3, so this cuts NAT data-processing charges on image pulls."
  type        = bool
  default     = true
}
