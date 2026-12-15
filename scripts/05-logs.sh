#!/usr/bin/env bash
# Tail application logs from CloudWatch.
#   ./05-logs.sh              # last 30 min, follow
#   SINCE=2h FILTER=ERROR ./05-logs.sh
source "$(dirname "$0")/common.sh"
require aws
load_tf_outputs
ARGS=(--since "${SINCE:-30m}" --format short)
[[ -n "${FILTER:-}" ]] && ARGS+=(--filter-pattern "${FILTER}")
[[ "${FOLLOW:-1}" == "1" ]] && ARGS+=(--follow)
log "Log group ${LOG_GROUP}"
aws logs tail "${LOG_GROUP}" "${ARGS[@]}"
