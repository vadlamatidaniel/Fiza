#!/usr/bin/env bash
# Read-only health report: service, deployments, ALB targets, HTTP check.
#   HEALTH_PATH=/health ./04-verify.sh
source "$(dirname "$0")/common.sh"
require aws curl
load_tf_outputs
: "${HEALTH_PATH:?Set HEALTH_PATH to the application health endpoint}"

log "Service"
aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].{status:status,desired:desiredCount,running:runningCount,pending:pendingCount,taskDef:taskDefinition}' --output table
log "Deployments"
aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].deployments[].{status:status,rollout:rolloutState,taskDef:taskDefinition,running:runningCount,failed:failedTasks}' --output table
log "Recent service events"
aws ecs describe-services --cluster "$CLUSTER" --services "$SERVICE" \
  --query 'services[0].events[:5].[createdAt,message]' --output text
log "ALB target health"
aws elbv2 describe-target-health --target-group-arn "$TARGET_GROUP_ARN" \
  --query 'TargetHealthDescriptions[].{ip:Target.Id,port:Target.Port,state:TargetHealth.State,reason:TargetHealth.Reason}' --output table
log "HTTP ${APP_URL}${HEALTH_PATH}"
curl -sS -o /dev/null -w 'HTTP %{http_code} in %{time_total}s\n' --max-time 10 "${APP_URL}${HEALTH_PATH}"
