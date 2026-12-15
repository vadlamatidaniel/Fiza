terraform {
  # use_lockfile (S3-native state locking) requires Terraform >= 1.10.
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  # The bootstrap stack deliberately uses LOCAL state: it creates the bucket
  # that every other stack stores its state in. Keep terraform.tfstate from
  # this folder somewhere safe (it is small and contains no secrets).
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Stack     = "bootstrap"
    }
  }
}
