variable "name_prefix" {
  type = string
}

variable "ecr_repository_arn" {
  type = string
}

variable "log_group_arn" {
  type = string
}

variable "secret_arns" {
  description = "Secrets Manager / SSM Parameter Store ARNs the container reads at startup (injected by ECS). Empty = no secret access."
  type        = list(string)
  default     = []
}

variable "secrets_kms_key_arns" {
  description = "Customer-managed KMS keys protecting those secrets (not needed for AWS-managed keys)."
  type        = list(string)
  default     = []
}

variable "enable_execute_command" {
  description = "Grant the task role the SSM permissions needed for `aws ecs execute-command` (interactive debugging)."
  type        = bool
  default     = false
}

variable "task_role_policy_json" {
  description = "Optional extra IAM policy document (JSON) for what the APPLICATION itself calls in AWS (e.g. read one S3 prefix). Keep empty until the code shows a real need."
  type        = string
  default     = ""
}
