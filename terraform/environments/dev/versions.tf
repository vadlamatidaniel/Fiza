terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial backend config: bucket/region come from backend.hcl
  # (terraform init -backend-config=backend.hcl) so no account-specific
  # values are committed. use_lockfile = S3-native state locking (no DynamoDB).
  backend "s3" {
    key          = "fiza/dev/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  # Guard rail: refuse to run against the wrong account.
  allowed_account_ids = var.allowed_account_ids

  default_tags {
    tags = merge(
      {
        Project     = var.project
        Application = "fiza-backend"
        Environment = var.environment
        ManagedBy   = "terraform"
      },
      var.extra_tags,
    )
  }
}
