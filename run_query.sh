#!/bin/bash
# =============================================================================
# GCP Demo — BigQuery Query Runner
# Usage: bash run_query.sh --q="SELECT * FROM \`project.dataset.table\`"
# Auth: requires active gcloud user login (run: gcloud auth login)
# =============================================================================

PROJECT_ID="<YOUR_PROJECT_ID>"
BQ_API="https://bigquery.googleapis.com/bigquery/v2/projects/${PROJECT_ID}/queries"

# =============================================================================
# Parse --q argument
# =============================================================================
QUERY=""
for arg in "$@"; do
  case "$arg" in
    --q=*) QUERY="${arg#--q=}" ;;
  esac
done

if [[ -z "$QUERY" ]]; then
  echo "Usage: bash run_query.sh --q=\"SELECT * FROM \`project.dataset.table\`\""
  exit 1
fi

# =============================================================================
# Basic SQL injection protection
# Blocks the most common patterns — not bulletproof, but sufficient for demo.
# =============================================================================
QUERY_UPPER=$(echo "$QUERY" | tr '[:lower:]' '[:upper:]')

BLOCKED_PATTERNS=(
  "DROP"
  "DELETE"
  "INSERT"
  "UPDATE"
  "TRUNCATE"
  "ALTER"
  "CREATE"
  "MERGE"
  "EXEC"
  "--"
  "/*"
  "INFORMATION_SCHEMA"
)

for pattern in "${BLOCKED_PATTERNS[@]}"; do
  if echo "$QUERY_UPPER" | grep -qF "$pattern"; then
    echo "ERROR: Query blocked — disallowed keyword detected: $pattern"
    exit 1
  fi
done

# =============================================================================
# Get access token and run query
# =============================================================================
TOKEN=$(gcloud auth print-access-token 2>/dev/null)
if [[ -z "$TOKEN" ]]; then
  echo "ERROR: Could not obtain access token. Run: gcloud auth login"
  exit 1
fi

echo "Running query: $QUERY"
echo ""

curl -s -X POST "$BQ_API" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{
    \"query\": $(echo "$QUERY" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))'),
    \"useLegacySql\": false
  }" | python3 -m json.tool
