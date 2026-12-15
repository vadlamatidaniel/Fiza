# =====================================================================
# Fiza backend - DEV
# Values marked "FROM REPO" must be confirmed by inspecting the backend
# code (Phase 1). They are intentionally left commented out so that
# `terraform plan` fails loudly instead of deploying a guess.
# =====================================================================

aws_region          = "us-east-1"                  # CONFIRM
azs                 = ["us-east-1a", "us-east-1b"] # CONFIRM (must match region)
allowed_account_ids = ["000000000000"]             # REPLACE with your dev account ID

project     = "fiza"
environment = "dev"

# ---- Networking ----
vpc_cidr          = "10.20.0.0/16" # CONFIRM no overlap with peered/VPN networks
nat_gateway_mode  = "single"       # dev: one NAT (~$33/mo). prod: per_az
alb_ingress_cidrs = ["0.0.0.0/0"]  # public; narrow to office/VPN CIDRs if dev should be private

# ---- Application: FROM REPO ----
# container_port    = <port the app binds to on 0.0.0.0>
# health_check_path = "<health endpoint>"
# image_tag is passed on the command line by the scripts: -var="image_tag=..."

task_cpu         = 256 # 0.25 vCPU
task_memory      = 512 # 0.5 GB - raise to 1024 if the app loads pandas/numpy data
cpu_architecture = "X86_64"
desired_count    = 1

# Non-secret config. The CORS variable NAME must match what the app reads (FROM REPO).
app_environment = {
  # "CORS_ALLOWED_ORIGINS" = "https://fiza-dev.example.com"
}

# Secrets: NAME => ARN only (values live in Secrets Manager / SSM).
app_secrets = {}

# ---- HTTPS (optional) ----
# Option A: existing ACM cert in this region
# certificate_arn = "arn:aws:acm:us-east-1:<acct>:certificate/<id>"
# Option B: let Terraform create + validate the cert and DNS alias in Route 53
# domain_name     = "fiza-api-dev.example.com"
# route53_zone_id = "Z0123456789ABCDEFGHIJ"

log_retention_days   = 14
ecr_keep_last_images = 10
