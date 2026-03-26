#!/usr/bin/env bash

# ------------------------------------------------------------
# Script to dump a MySQL schema using MySQL Shell with specific
# compatibility and dump options.
# ------------------------------------------------------------

set -euo pipefail

# -------------------------- Configuration --------------------------
# Adjust the variables below to match your environment.
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-}"          # Leave empty for passwordless or prompt.
DB_NAME="${DB_NAME:-my_schema}"

# Directory for the dump output
OUTPUT_DIR="dump_output"

# Compatibility options as required by the user
COMPATIBILITY_OPTIONS=(
  "force_innodb"
  "strip_restricted_grants"
  "strip_definers"
  "skip_invalid_accounts"
  "strip_tablespaces"
  "ignore_wildcard_grants"
  "force_non_standard_fks"
)

# Dump options – include dryRun mode as requested
DDL_ONLY=true
TARGET_VERSION="8.4.0"
DRY_RUN=true
THREADS=6
CONSISTENCY=true
BYTES_PER_CHUNK="128M"

# Helper to build a JSON‑compatible array string for MySQL Shell
array_to_json() {
  local arr=("$@")
  local json="["
  for item in "${arr[@]}"; do
    json+="'${item}',"
  done
  json="${json%,}]"
  echo "$json"
}

 # Build JSON array for compatibility options only
 compat_json=$(array_to_json "${COMPATIBILITY_OPTIONS[@]}")

echo "=== Dumping schema '${DB_NAME}' with ddlOnly=${DDL_ONLY}, targetVersion=${TARGET_VERSION} ==="

mysqlsh --user="${DB_USER}" --host="${DB_HOST}" ${DB_PASS:+--password="${DB_PASS}"} \
  --js -e "util.dumpSchemas(['${DB_NAME}'], '${OUTPUT_DIR}', {
    ddlOnly: ${DDL_ONLY},
    targetVersion: '${TARGET_VERSION}',
    dryRun: ${DRY_RUN},
    compatibility: ${compat_json},
    threads: ${THREADS},
    consistency: ${CONSISTENCY},
    bytesPerChunk: '${BYTES_PER_CHUNK}'
  });"

echo "Dump completed. Files are stored in '${OUTPUT_DIR}'."
