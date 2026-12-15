#!/usr/bin/env bash
# Point the service back at a previous task-definition revision.
# Non-destructive: no revisions or images are deleted.
#   ./06-rollback.sh            # previous revision of the family
#   ./06-rollback.sh 7          # specific revision number
#   ./06-rollback.sh arn:aws:ecs:...:task-definition/fiza-dev-backend:7
source "$(dirname "$0")/common.sh"
require aws
load_tf_outputs

CURRENT_TD="$(aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" --query 'services[0].taskDefinition' --output text)"
CURRENT_REV="${CURRENT_TD##*:}"
log "Current: ${CURRENT_TD}"

TARGET="${1:-}"
if [[ -z "$TARGET" ]]; then
  TARGET="$(aws ecs list-task-definitions --family-prefix "$TASK_FAMILY" --status ACTIVE --sort DESC \
    --query 'taskDefinitionArns' --output text | tr '\t' '\n' \
    | awk -F: -v cur="$CURRENT_REV" '$NF < cur {print; exit}')"
  [[ -n "$TARGET" ]] || die "No earlier ACTIVE revision found."
elif [[ "$TARGET" =~ ^[0-9]+$ ]]; then
  TARGET="${TASK_FAMILY}:${TARGET}"
fi

IMAGE="$(aws ecs describe-task-definition --task-definition "$TARGET" \
  --query "taskDefinition.containerDefinitions[?name=='${CONTAINER_NAME}'].image | [0]" --output text)"
log "Rollback target: ${TARGET}"
log "Image         : ${IMAGE}"
read -r -p "Type 'rollback' to proceed: " ans
[[ "$ans" == "rollback" ]] || die "Aborted."

aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" --task-definition "$TARGET" >/dev/null
log "Waiting for service to stabilise"
aws ecs wait services-stable --cluster "$CLUSTER" --services "$SERVICE"
log "Rolled back to ${TARGET}."
