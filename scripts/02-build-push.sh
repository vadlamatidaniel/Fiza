#!/usr/bin/env bash
# Build the backend image with a UNIQUE tag, push to ECR, show scan results.
#   ./02-build-push.sh            (builds backend/; override with APP_DIR=...)
# Prints the tag on the last line (consumed by 03-deploy.sh).
source "$(dirname "$0")/common.sh"
require aws docker git

[[ -f "${APP_DIR}/Dockerfile" ]] || die "No Dockerfile in APP_DIR=${APP_DIR}"
load_tf_outputs

PLATFORM="${PLATFORM:-linux/amd64}" # linux/arm64 if cpu_architecture=ARM64
GIT_SHA="$(git -C "${APP_DIR}" rev-parse --short=8 HEAD 2>/dev/null || echo nogit)"
if [[ -n "$(git -C "${APP_DIR}" status --porcelain -- . 2>/dev/null || true)" ]]; then
  warn "Working tree has uncommitted changes; tag will be marked -dirty."
  GIT_SHA="${GIT_SHA}-dirty"
fi
IMAGE_TAG="${IMAGE_TAG:-${GIT_SHA}-$(date -u +%Y%m%dT%H%M%SZ)}"
REGISTRY="${ECR_REPO_URL%%/*}"

log "Building ${ECR_REPO_URL}:${IMAGE_TAG} (${PLATFORM})"
docker build --platform "${PLATFORM}" \
  --label "org.opencontainers.image.revision=${GIT_SHA}" \
  -t "fiza-backend:${IMAGE_TAG}" "${APP_DIR}"

log "Authenticating Docker to ${REGISTRY} (token valid 12h, not stored in this repo)"
aws ecr get-login-password | docker login --username AWS --password-stdin "${REGISTRY}"

docker tag "fiza-backend:${IMAGE_TAG}" "${ECR_REPO_URL}:${IMAGE_TAG}"
log "Pushing"
docker push "${ECR_REPO_URL}:${IMAGE_TAG}"

REPO_NAME="${ECR_REPO_URL#*/}"
log "Waiting for ECR basic scan"
if aws ecr wait image-scan-complete --repository-name "${REPO_NAME}" --image-id imageTag="${IMAGE_TAG}" 2>/dev/null; then
  aws ecr describe-image-scan-findings --repository-name "${REPO_NAME}" --image-id imageTag="${IMAGE_TAG}" \
    --query 'imageScanFindings.findingSeverityCounts' --output table || true
else
  warn "Scan not complete yet; check later in the ECR console."
fi

log "Pushed tag:"
echo "${IMAGE_TAG}"
