#!/usr/bin/env bash
# Shared settings for Fiza deploy scripts. Source, don't execute.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENVIRONMENT="${ENVIRONMENT:-dev}"
TF_DIR="${REPO_ROOT}/terraform/environments/${ENVIRONMENT}"

# Fiza backend source (contains the Dockerfile): backend/ in this repo. Override with APP_DIR.
APP_DIR="${APP_DIR:-${REPO_ROOT}/backend}"

# Credentials come ONLY from the standard AWS chain (SSO profile / assumed role).
# Example: export AWS_PROFILE=fiza-dev-deployer
: "${AWS_REGION:?Set AWS_REGION (e.g. export AWS_REGION=us-east-1)}"
export AWS_REGION AWS_DEFAULT_REGION="${AWS_REGION}"
export AWS_PAGER=""

log()  { printf '\033[1;34m[%s]\033[0m %s\n' "$(date -u +%H:%M:%SZ)" "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

require() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 || die "Missing required tool: $c"; done; }

# Read a Terraform output from the environment's state.
tf_out() { terraform -chdir="${TF_DIR}" output -raw "$1"; }

load_tf_outputs() {
  require terraform
  ECR_REPO_URL="$(tf_out ecr_repository_url)"
  CLUSTER="$(tf_out ecs_cluster_name)"
  SERVICE="$(tf_out ecs_service_name)"
  TASK_FAMILY="$(tf_out task_definition_family)"
  CONTAINER_NAME="$(tf_out container_name)"
  LOG_GROUP="$(tf_out log_group_name)"
  TARGET_GROUP_ARN="$(tf_out target_group_arn)"
  APP_URL="$(tf_out app_url)"
  export ECR_REPO_URL CLUSTER SERVICE TASK_FAMILY CONTAINER_NAME LOG_GROUP TARGET_GROUP_ARN APP_URL
}
