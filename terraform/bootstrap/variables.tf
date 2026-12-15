variable "aws_region" {
  description = "Region for the Terraform state bucket."
  type        = string
}

variable "project" {
  description = "Project prefix used in resource names."
  type        = string
  default     = "fiza"
}

variable "state_bucket_name" {
  description = "Optional explicit bucket name. Leave empty to use <project>-tfstate-<account_id>-<region>, which is globally unique without hardcoding the account ID."
  type        = string
  default     = ""
}

variable "noncurrent_version_retention_days" {
  description = "How long old state versions are kept (for recovery) before expiry."
  type        = number
  default     = 90
}
