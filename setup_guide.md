# GCP CSV Query Demo — UI Setup Guide

**Architecture:** Cloud Storage → BigQuery → BigQuery REST API
**Auth:** Google account default login (no service account key file needed)

---

## Dummy CSV Data

Save the following as `employees.csv` on your machine before starting.

```csv
id,name,department,salary,hire_date
1,Alice Johnson,Engineering,95000,2021-03-15
2,Bob Smith,Marketing,72000,2020-07-01
3,Carol White,Engineering,88000,2019-11-22
4,David Brown,Sales,65000,2022-01-10
5,Eve Davis,HR,70000,2021-06-30
6,Frank Miller,Engineering,102000,2018-04-05
7,Grace Lee,Marketing,68000,2023-02-14
8,Henry Wilson,Sales,71000,2020-09-18
9,Iris Taylor,HR,67000,2022-08-25
10,Jack Anderson,Engineering,91000,2021-12-01
```

---

## Step 1 — Select / Create a Project

1. Go to [console.cloud.google.com](https://console.cloud.google.com)
2. Click the project dropdown at the top of the page.
3. Select an existing project or click **New Project**, give it a name, and click **Create**.
4. Note your **Project ID** — you'll need it in later steps.

---

## Step 2 — Enable Required APIs

1. In the left nav, go to **APIs & Services → Library**.
2. Search for and **Enable** each of the following:
   - **Cloud Storage** (`storage.googleapis.com`)
   - **BigQuery API** (`bigquery.googleapis.com`)

> Only 2 APIs are needed. No Cloud Functions, Cloud Run, Cloud Build, or Artifact Registry required.

---

## Step 3 — Create a Cloud Storage Bucket

1. Go to **Cloud Storage → Buckets**.
2. Click **+ Create**.
3. Configure:
   - **Name:** `<YOUR_PROJECT_ID>-csv-demo` (must be globally unique)
   - **Region:** `us-central1` (single region)
   - **Storage class:** Standard
   - **Access control:** Uniform
4. Click **Create**.

### Upload the CSV

1. Click into the bucket you just created.
2. Click **Upload files**.
3. Select your `employees.csv` file and upload it.

---

## Step 4 — Create a BigQuery Dataset

1. Go to **BigQuery**.
2. In the Explorer panel, click the three dots next to your project name → **Create dataset**.
3. Configure:
   - **Dataset ID:** `csv_demo`
   - **Location type:** Multi-region → `US`
4. Click **Create dataset**.

---

## Step 5 — Load the CSV into BigQuery

1. Expand your project in the Explorer, click the `csv_demo` dataset → **Create table**.
2. Configure the source:
   - **Create table from:** Google Cloud Storage
   - **File path:** `<YOUR_PROJECT_ID>-csv-demo/employees.csv`
   - **File format:** CSV
3. Configure the destination:
   - **Table:** `employees`
4. Under **Schema**, check **Auto detect**.
5. Under **Advanced options**, set **Header rows to skip** to `1`.
6. Click **Create table**.
7. Once the job completes, click **Preview** on the table to verify the data loaded correctly.

---

## Step 6 — Query via the BigQuery REST API

The BigQuery REST API is available to any authenticated user with access to the project — no Cloud Function or additional infrastructure needed. Authentication is handled by a short-lived OAuth token tied to your logged-in Google account.

### Get an access token

In any terminal with the gcloud CLI installed and logged in:

```bash
gcloud auth print-access-token
```

Copy the token output — it is valid for ~1 hour.

### Make API calls

Replace `<YOUR_PROJECT_ID>` and `<TOKEN>` in the examples below.

**All records**
```bash
curl -s -X POST \
  "https://bigquery.googleapis.com/bigquery/v2/projects/<YOUR_PROJECT_ID>/queries" \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "query": "SELECT * FROM `<YOUR_PROJECT_ID>.csv_demo.employees` ORDER BY id",
    "useLegacySql": false
  }'
```

**Filter by department**
```bash
curl -s -X POST \
  "https://bigquery.googleapis.com/bigquery/v2/projects/<YOUR_PROJECT_ID>/queries" \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "query": "SELECT * FROM `<YOUR_PROJECT_ID>.csv_demo.employees` WHERE department = '\''Engineering'\'' ORDER BY salary DESC",
    "useLegacySql": false
  }'
```

**Filter by minimum salary**
```bash
curl -s -X POST \
  "https://bigquery.googleapis.com/bigquery/v2/projects/<YOUR_PROJECT_ID>/queries" \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "query": "SELECT * FROM `<YOUR_PROJECT_ID>.csv_demo.employees` WHERE salary > 80000 ORDER BY salary DESC",
    "useLegacySql": false
  }'
```

### Expected response shape

```json
{
  "kind": "bigquery#queryResponse",
  "schema": { "fields": [ ... ] },
  "rows": [
    { "f": [ {"v": "1"}, {"v": "Alice Johnson"}, {"v": "Engineering"}, {"v": "95000"}, {"v": "2021-03-15"} ] }
  ],
  "totalRows": "10",
  "jobComplete": true
}
```

> You can also run the same queries interactively in the BigQuery UI by clicking **+ New query** in the editor and pasting the SQL directly — no token needed there.

---

## Architecture Summary

```
employees.csv
     │
     ▼
Cloud Storage Bucket        ← raw file storage
     │
     │ (load job)
     ▼
BigQuery Table              ← queryable data warehouse
     │
     │ (SQL over HTTPS)
     ▼
BigQuery REST API           ← built-in HTTP endpoint, auth via OAuth token
     │
     ▼
JSON Response
```
