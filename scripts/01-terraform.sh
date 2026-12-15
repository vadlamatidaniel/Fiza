#!/usr/bin/env bash
# Terraform lifecycle for an environment.
#
#   ./01-terraform.sh init                 # init remote backend (needs backend.hcl)
#   ./01-terraform.sh validate             # fmt check + validate
#   ./01-terraform.sh test                 # offline plan tests (mocked AWS, no credentials)
#   ./01-terraform.sh plan-ecr             # FIRST DEPLOY ONLY: plan just the ECR repo
#   ./01-terraform.sh plan   <image_tag>   # full plan, saved to tfplan
#   ./01-terraform.sh apply                # applies the SAVED plan only (after review/approval)
#
# There is deliberately no `destroy` subcommand.
source "$(dirname "$0")/common.sh"
require terraform

CMD="${1:-}"; shift || true
cd "${TF_DIR}" || die "Missing ${TF_DIR}"

case "$CMD" in
  init)
    [[ -f backend.hcl ]] || die "Create ${TF_DIR}/backend.hcl from backend.hcl.example (bucket = bootstrap output)."
    terraform init -backend-config=backend.hcl -input=false
    ;;
  validate)
    terraform fmt -recursive -check "${REPO_ROOT}/terraform"
    terraform validate
    ;;
  test)
    terraform test
    ;;
  plan-ecr)
    # The ECS service needs an image to exist. On the very first deployment we
    # create only the ECR repository, push an image, then plan everything.
    terraform plan -input=false -target=module.ecr -var="image_tag=bootstrap-placeholder" -out=tfplan
    ;;
  plan)
    TAG="${1:?usage: plan <image_tag>}"
    terraform plan -input=false -var="image_tag=${TAG}" -out=tfplan
    terraform show -no-color tfplan > tfplan.txt
    log "Plan saved to ${TF_DIR}/tfplan (human-readable: tfplan.txt). Review it before apply."
    ;;
  apply)
    [[ -f tfplan ]] || die "No saved plan. Run plan first."
    terraform show tfplan | tail -n 5
    read -r -p "Type 'apply' to apply this saved plan: " ans
    [[ "$ans" == "apply" ]] || die "Aborted."
    terraform apply -input=false tfplan
    rm -f tfplan tfplan.txt
    ;;
  *)
    sed -n '2,13p' "$0"; exit 1 ;;
esac
