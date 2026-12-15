variable "name_prefix" {
  type = string
}

variable "retention_in_days" {
  description = "Log retention. Short retention keeps dev storage costs near zero."
  type        = number
  default     = 14
}

variable "kms_key_arn" {
  description = "Optional customer-managed KMS key for log encryption (~$1/month per key). Logs are encrypted at rest with AWS-owned keys when null."
  type        = string
  default     = null
}
