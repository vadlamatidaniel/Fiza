variable "repository_name" {
  type = string
}

variable "keep_last_images" {
  description = "Number of tagged images retained (rollback window). ~$0.10/GB-month storage."
  type        = number
  default     = 10
}

variable "untagged_expiry_days" {
  type    = number
  default = 7
}
