#!/usr/bin/env bash
set -euo pipefail

MODE="${1:?Specify preview or apply}"

case "$MODE" in
  preview|apply) ;;
  *) exit 1 ;;
esac

# Protect temporary Terraform files
umask 077

WORK_DIR=$(mktemp -d "$RUNNER_TEMP/terraform.XXXXXX")
trap 'rm -rf -- "$WORK_DIR"' EXIT

VAR_FILE="$WORK_DIR/infrastructure.tfvars"
PLAN_FILE="$WORK_DIR/infrastructure.tfplan"
PLAN_JSON="$WORK_DIR/plan.json"
PLAN_LOG="$WORK_DIR/plan.log"
APPLY_LOG="$WORK_DIR/apply.log"
ACTIONS_FILE="$WORK_DIR/actions.json"

test -n "$TF_INFRASTRUCTURE_TFVARS"
printf '%s\n' "$TF_INFRASTRUCTURE_TFVARS" > "$VAR_FILE"

# Report errors without exposing complete logs
report_failure() {
  echo "::error::Terraform $1 failed."

  grep -Eo \
    'not authorized to perform: [[:alnum:]]+:[[:alnum:]]+|[[:alnum:]]*(AccessDenied|UnauthorizedOperation)[[:alnum:]]*' \
    "$2" | sort -u || true

  exit 1
}

# Initialise the remote backend
terraform -chdir=terraform/infrastructure init \
  -lockfile=readonly \
  -backend-config="bucket=$TF_STATE_BUCKET" \
  -backend-config="region=$AWS_REGION"

# Generate a saved infrastructure plan
terraform -chdir=terraform/infrastructure plan \
  -var-file="$VAR_FILE" \
  -lock-timeout=120s \
  -no-color \
  -out="$PLAN_FILE" > "$PLAN_LOG" 2>&1 ||
  report_failure plan "$PLAN_LOG"

terraform -chdir=terraform/infrastructure show \
  -json "$PLAN_FILE" > "$PLAN_JSON"

# Extract resource addresses and proposed actions
jq -cS '
  [
    .resource_changes[]?
    | select(.mode == "managed")
    | select(.change.actions != ["no-op"])
    | {address, actions: .change.actions}
  ] | sort_by(.address)
' "$PLAN_JSON" > "$ACTIONS_FILE"

# Reject destructive changes and replacements
if ! jq -e '
  all(.[]; .actions == ["create"] or .actions == ["update"])
' "$ACTIONS_FILE" > /dev/null; then
  echo "::error::Deployment contains prohibited resource actions."
  exit 1
fi

# Calculate the resource action fingerprint
FINGERPRINT=$(sha256sum "$ACTIONS_FILE" | cut -d ' ' -f 1)

# Record the plan summary
echo "## Infrastructure $MODE" >> "$GITHUB_STEP_SUMMARY"

jq -r '
  "Plan: \([.[] | select(.actions == ["create"])] | length) to add, \([.[] | select(.actions == ["update"])] | length) to change, 0 to destroy."
' "$ACTIONS_FILE" | tee -a "$GITHUB_STEP_SUMMARY"

if [[ "$MODE" == "preview" ]]; then
  echo "fingerprint=$FINGERPRINT" >> "$GITHUB_OUTPUT"
  exit 0
fi

# Reject unexpected changes after approval
if [[ "$FINGERPRINT" != "${EXPECTED_PLAN_FINGERPRINT:-}" ]]; then
  echo "::error::Resource actions changed after approval."
  exit 1
fi

# Apply the newly generated and verified plan
terraform -chdir=terraform/infrastructure apply \
  -lock-timeout=120s \
  -no-color \
  "$PLAN_FILE" > "$APPLY_LOG" 2>&1 ||
  report_failure apply "$APPLY_LOG"

echo "Infrastructure deployment successful." |
  tee -a "$GITHUB_STEP_SUMMARY"