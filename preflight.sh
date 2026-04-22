#!/bin/bash
# =============================================================================
# GCP Demo — Preflight Check
# Verifies all prerequisites without creating any GCP resources.
# =============================================================================

PROJECT_ID="<YOUR_PROJECT_ID>"   # keep in sync with setup.sh

PASS=0
FAIL=0

ok()   { echo "  [PASS] $1"; ((PASS++)); }
fail() { echo "  [FAIL] $1"; ((FAIL++)); }
info() { echo "  [INFO] $1"; }

echo ""
echo "============================================================"
echo "  GCP Demo — Preflight Check"
echo "============================================================"

# ------------------------------------------------------------
echo ""
echo "--- 1. Required tools ---"
# ------------------------------------------------------------
for tool in gcloud gsutil bq curl python3; do
  if command -v "$tool" &>/dev/null; then
    ok "$tool found ($(command -v $tool))"
  else
    fail "$tool not found — install the Google Cloud CLI and ensure python3/curl are on PATH"
  fi
done

# ------------------------------------------------------------
echo ""
echo "--- 2. gcloud authentication ---"
# ------------------------------------------------------------
ACTIVE_ACCOUNT=$(gcloud auth list --filter=status:ACTIVE --format="value(account)" 2>/dev/null)
if [[ -n "$ACTIVE_ACCOUNT" ]]; then
  ok "Active gcloud account: $ACTIVE_ACCOUNT"
else
  fail "No active gcloud account — run: gcloud auth login"
fi

ADC_FILE="$HOME/.config/gcloud/application_default_credentials.json"
ADC_FILE_WIN="$APPDATA/gcloud/application_default_credentials.json"
if [[ -f "$ADC_FILE" ]] || [[ -f "$ADC_FILE_WIN" ]]; then
  ok "Application Default Credentials file present"
else
  fail "No Application Default Credentials — run: gcloud auth application-default login"
fi

# ------------------------------------------------------------
echo ""
echo "--- 3. Project access ---"
# ------------------------------------------------------------
if [[ "$PROJECT_ID" == "<YOUR_PROJECT_ID>" ]]; then
  fail "PROJECT_ID not set — update it at the top of this script"
else
  PROJECT_INFO=$(gcloud projects describe "$PROJECT_ID" --format="value(lifecycleState)" 2>/dev/null)
  if [[ "$PROJECT_INFO" == "ACTIVE" ]]; then
    ok "Project '$PROJECT_ID' is active and accessible"
  else
    fail "Cannot access project '$PROJECT_ID' — check the ID and your permissions"
  fi
fi

# ------------------------------------------------------------
echo ""
echo "--- 4. Billing ---"
# ------------------------------------------------------------
BILLING=$(gcloud beta billing projects describe "$PROJECT_ID" --format="value(billingEnabled)" 2>/dev/null)
if [[ "$BILLING" == "True" ]]; then
  ok "Billing is enabled on '$PROJECT_ID'"
else
  fail "Billing is NOT enabled — GCS and BigQuery require an active billing account"
fi

# ------------------------------------------------------------
echo ""
echo "--- 5. Required APIs ---"
# ------------------------------------------------------------
for api in storage.googleapis.com bigquery.googleapis.com; do
  STATE=$(gcloud services list --project="$PROJECT_ID" --filter="name:$api" --format="value(state)" 2>/dev/null)
  if [[ "$STATE" == "ENABLED" ]]; then
    ok "$api is enabled"
  else
    info "$api is NOT enabled — setup.sh will enable it, but consider doing it now to save demo time"
    ((PASS++))  # not a hard blocker; script handles it
  fi
done

# ------------------------------------------------------------
echo ""
echo "--- 6. IAM permissions ---"
# ------------------------------------------------------------
if [[ -z "$ACTIVE_ACCOUNT" ]]; then
  fail "Skipping IAM check — no active account detected"
else
  GRANTED_ROLES=$(gcloud projects get-iam-policy "$PROJECT_ID" \
    --flatten="bindings[].members" \
    --format="value(bindings.role)" \
    --filter="bindings.members:$ACTIVE_ACCOUNT" 2>/dev/null)

  # Owner/editor cover all required permissions; also accept the specific admin roles
  if echo "$GRANTED_ROLES" | grep -qE "roles/owner|roles/editor|roles/storage.admin"; then
    ok "Storage access confirmed for $ACTIVE_ACCOUNT ($( echo "$GRANTED_ROLES" | tr '\n' ' '))"
  else
    fail "No sufficient storage role found for $ACTIVE_ACCOUNT — need roles/owner, roles/editor, or roles/storage.admin"
  fi

  if echo "$GRANTED_ROLES" | grep -qE "roles/owner|roles/editor|roles/bigquery.admin"; then
    ok "BigQuery access confirmed for $ACTIVE_ACCOUNT"
  else
    fail "No sufficient BigQuery role found for $ACTIVE_ACCOUNT — need roles/owner, roles/editor, or roles/bigquery.admin"
  fi
fi

# ------------------------------------------------------------
echo ""
echo "--- 7. employees.csv ---"
# ------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "$SCRIPT_DIR/employees.csv" ]]; then
  ok "employees.csv found"
else
  fail "employees.csv not found — it should be in the same directory as setup.sh"
fi

# ------------------------------------------------------------
echo ""
echo "============================================================"
echo "  Results: $PASS passed, $FAIL failed"
echo "============================================================"
if [[ $FAIL -eq 0 ]]; then
  echo "  All checks passed — you're ready to run setup.sh"
else
  echo "  Fix the items above before running setup.sh"
fi
echo ""
