#!/bin/bash
# =============================================================================
# GCP CSV Query Demo - CLI Setup Script
# Architecture: Cloud Storage → BigQuery → BigQuery REST API
# Auth: gcloud application-default login (run manually before this script)
# APIs required: storage.googleapis.com, bigquery.googleapis.com
# =============================================================================

set -e  # Exit on any error

# =============================================================================
# CONFIGURATION — update these before running
# =============================================================================
PROJECT_ID="<YOUR_PROJECT_ID>"
REGION="us-central1"
BUCKET_NAME="${PROJECT_ID}-csv-demo"
DATASET_NAME="csv_demo"
TABLE_NAME="employees"

# =============================================================================
# STEP 1: Authenticate and set project
# =============================================================================
echo ">>> Step 1: Setting project..."
echo "NOTE: Ensure you have run 'gcloud auth application-default login' before executing this script."
gcloud config set project "$PROJECT_ID"

# =============================================================================
# STEP 2: Enable required APIs
# =============================================================================
echo ">>> Step 2: Enabling APIs..."
gcloud services enable \
  storage.googleapis.com \
  bigquery.googleapis.com \
  --project="$PROJECT_ID"

# =============================================================================
# STEP 3: Create Cloud Storage bucket and upload CSV
# =============================================================================
echo ">>> Step 3: Creating storage bucket..."
gcloud storage buckets create "gs://${BUCKET_NAME}" \
  --project="$PROJECT_ID" \
  --location="$REGION" \
  --uniform-bucket-level-access

echo ">>> Uploading CSV to bucket..."
gcloud storage cp employees.csv "gs://${BUCKET_NAME}/employees.csv"

# =============================================================================
# STEP 4: Create BigQuery dataset and load CSV
# =============================================================================
echo ">>> Step 4: Creating BigQuery dataset..."
bq --project_id="$PROJECT_ID" mk \
  --dataset \
  --location="US" \
  --description="CSV demo dataset" \
  "${PROJECT_ID}:${DATASET_NAME}"

echo ">>> Loading CSV into BigQuery..."
bq --project_id="$PROJECT_ID" load \
  --autodetect \
  --source_format=CSV \
  --skip_leading_rows=1 \
  "${DATASET_NAME}.${TABLE_NAME}" \
  "gs://${BUCKET_NAME}/employees.csv"

# =============================================================================
# STEP 5: Query via BigQuery REST API
# Obtains a short-lived OAuth token from your active gcloud login —
# no service account key file required.
# =============================================================================
echo ">>> Step 5: Querying via BigQuery REST API..."

TOKEN=$(gcloud auth print-access-token)
BQ_API="https://bigquery.googleapis.com/bigquery/v2/projects/${PROJECT_ID}/queries"

echo ""
echo "--- Query 1: All records ---"
curl -s -X POST "$BQ_API" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{
    \"query\": \"SELECT * FROM \`${PROJECT_ID}.${DATASET_NAME}.${TABLE_NAME}\` ORDER BY id\",
    \"useLegacySql\": false
  }" | python3 -m json.tool

echo ""
echo "--- Query 2: Engineering department only ---"
curl -s -X POST "$BQ_API" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{
    \"query\": \"SELECT * FROM \`${PROJECT_ID}.${DATASET_NAME}.${TABLE_NAME}\` WHERE department = 'Engineering' ORDER BY salary DESC\",
    \"useLegacySql\": false
  }" | python3 -m json.tool

echo ""
echo "--- Query 3: Salary above 80,000 ---"
curl -s -X POST "$BQ_API" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d "{
    \"query\": \"SELECT * FROM \`${PROJECT_ID}.${DATASET_NAME}.${TABLE_NAME}\` WHERE salary > 80000 ORDER BY salary DESC\",
    \"useLegacySql\": false
  }" | python3 -m json.tool

# =============================================================================
# DONE
# =============================================================================
echo ""
echo "================================================================"
echo "  Setup complete!"
echo "================================================================"
echo "  Bucket  : gs://${BUCKET_NAME}/employees.csv"
echo "  Table   : ${PROJECT_ID}.${DATASET_NAME}.${TABLE_NAME}"
echo ""
echo "  To run additional queries, get a fresh token and POST to:"
echo "  ${BQ_API}"
echo ""
echo "  Example:"
echo "    TOKEN=\$(gcloud auth print-access-token)"
echo "    curl -s -X POST \"${BQ_API}\" \\"
echo "      -H \"Authorization: Bearer \${TOKEN}\" \\"
echo "      -H \"Content-Type: application/json\" \\"
echo "      -d '{\"query\":\"SELECT * FROM \`${PROJECT_ID}.${DATASET_NAME}.${TABLE_NAME}\`\",\"useLegacySql\":false}'"
echo "================================================================"
