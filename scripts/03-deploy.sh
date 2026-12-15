#!/usr/bin/env bash
# Roll out an image tag: clone the service's CURRENT task definition (keeps env,
# secrets, roles, sizing), swap only the image, register a new revision,
# update the service and wait for it to become stable.
#   ./03-deploy.sh <image_tag>
source "$(dirname "$0")/common.sh"
require aws jq
TAG="${1:?usage: 03-deploy.sh <image_tag>}"
[[ "$TAG" == "latest" ]] && die "Refusing to deploy 'latest'. Use a unique tag."
load_tf_outputs

REPO_NAME="${ECR_REPO_URL#*/}"
aws ecr describe-images --repository-name "${REPO_NAME}" --image-ids imageTag="${TAG}" >/dev/null \
  || die "Tag ${TAG} not found in ECR."

CURRENT_TD="$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].taskDefinition' --output text)"
log "Current task definition: ${CURRENT_TD}"
echo "${CURRENT_TD}" > "${TF_DIR}/.last-known-good-taskdef"   # rollback hint

NEW_IMAGE="${ECR_REPO_URL}:${TAG}"
aws ecs describe-task-definition --task-definition "$CURRENT_TD" --query taskDefinition --output json \
  | jq --arg IMG "$NEW_IMAGE" --arg NAME "$CONTAINER_NAME" '
      .containerDefinitions |= map(if .name == $NAME then .image = $IMG else . end)
      | del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities,
            .registeredAt, .registeredBy, .deregisteredAt)' \
  > /tmp/fiza-taskdef.json

NEW_TD="$(aws ecs register-task-definition --cli-input-json file:///tmp/fiza-taskdef.json \
  --query 'taskDefinition.taskDefinitionArn' --output text)"
rm -f /tmp/fiza-taskdef.json
log "Registered: ${NEW_TD}"

aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$NEW_TD" \
  --query 'service.deployments[0].{id:id,status:status,rollout:rolloutState}' --output table

log "Waiting for service to stabilise (up to ~10 min). Circuit breaker auto-rolls back on failure."
if ! aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE"; then
  warn "Service did not stabilise. Inspect: ./05-logs.sh and ./04-verify.sh"
  exit 1
fi

RUNNING_TD="$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" --query 'services[0].taskDefinition' --output text)"
if [[ "$RUNNING_TD" != "$NEW_TD" ]]; then
  die "Circuit breaker rolled back to ${RUNNING_TD}. New revision was unhealthy - check logs."
fi
log "Deployed ${TAG} successfully."
