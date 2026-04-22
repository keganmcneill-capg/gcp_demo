#!/bin/bash
# =============================================================================
# GCP Demo — Teardown Script
# Removes all GCP resources created by setup.sh.
# Run after each demo to reset for the next run.
# =============================================================================

PROJECT_ID="<YOUR_PROJECT_ID>"
BUCKET_NAME="${PROJECT_ID}-csv-demo"
DATASET_NAME="csv_demo"

echo ""
echo "================================================================"
echo "  GCP Demo — Teardown"
echo "================================================================"
echo "  This will permanently delete:"
echo "    - GCS bucket : gs://${BUCKET_NAME}"
echo "    - BQ dataset : ${PROJECT_ID}:${DATASET_NAME}"
echo ""
read -r -p "  Proceed? (y/N): " CONFIRM
if [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]]; then
  echo "  Aborted."
  exit 0
fi
echo ""

# =============================================================================
# STEP 1: Delete Cloud Storage bucket (and all contents)
# =============================================================================
echo ">>> Step 1: Deleting GCS bucket..."
if gcloud storage ls "gs://${BUCKET_NAME}" &>/dev/null; then
  gcloud storage rm --recursive "gs://${BUCKET_NAME}"
  echo "  Deleted gs://${BUCKET_NAME}"
else
  echo "  Bucket gs://${BUCKET_NAME} not found — skipping"
fi

# =============================================================================
# STEP 2: Delete BigQuery dataset (and all tables)
# =============================================================================
echo ">>> Step 2: Deleting BigQuery dataset..."
if bq --project_id="$PROJECT_ID" ls "$DATASET_NAME" &>/dev/null; then
  bq --project_id="$PROJECT_ID" rm -r -f "${PROJECT_ID}:${DATASET_NAME}"
  echo "  Deleted dataset ${PROJECT_ID}:${DATASET_NAME}"
else
  echo "  Dataset ${DATASET_NAME} not found — skipping"
fi

# =============================================================================
# DONE
# =============================================================================
echo ""
echo "================================================================"
echo "  Teardown complete — ready for next demo run."
echo "  Next step: bash setup.sh"
echo "================================================================"
echo ""
