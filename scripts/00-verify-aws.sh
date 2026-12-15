#!/usr/bin/env bash
# Step 1: confirm WHO you are and WHERE you are deploying before touching anything.
# Read-only. Fails if credentials are root or the account is not the expected one.
source "$(dirname "$0")/common.sh"
require aws

log "AWS CLI: $(aws --version 2>&1)"
IDENTITY_JSON="$(aws sts get-caller-identity --output json)" || die "No valid AWS credentials. Run: aws sso login --profile <profile>"
ACCOUNT="$(echo "$IDENTITY_JSON" | python3 -c 'import json,sys;print(json.load(sys.stdin)["Account"])')"
ARN="$(echo "$IDENTITY_JSON" | python3 -c 'import json,sys;print(json.load(sys.stdin)["Arn"])')"

log "Account : ${ACCOUNT}"
log "Caller  : ${ARN}"
log "Region  : ${AWS_REGION}"

[[ "$ARN" == *":root" ]] && die "You are using ROOT credentials. Stop. Use an IAM Identity Center / IAM role instead."

if [[ -n "${EXPECTED_ACCOUNT_ID:-}" && "$ACCOUNT" != "$EXPECTED_ACCOUNT_ID" ]]; then
  die "Account ${ACCOUNT} != EXPECTED_ACCOUNT_ID ${EXPECTED_ACCOUNT_ID}. Wrong profile?"
fi

# shellcheck disable=SC2016  # backticks are JMESPath literals, not shell
aws ec2 describe-availability-zones --query 'AvailabilityZones[?State==`available`].ZoneName' --output text \
  | xargs -n1 printf '  AZ available: %s\n'
log "Identity check passed."
