#!/usr/bin/env bash

# ------------------------------------------------------------
# Script to dump a MySQL schema while excluding specific tables,
# create staging copies of the excluded tables (with a `_staging`
# suffix), promote the `rowid` column to a primary key, and then
# dump only the staging tables.
#
# After all operations are complete the script echoes a command
# that can be used to delete the staging tables.
# ------------------------------------------------------------

set -euo pipefail

# -------------------------- Configuration --------------------------
# Adjust the variables below to match your environment.
#DB_HOST="${DB_HOST:-localhost}"
#DB_USER="${DB_USER:-root}"
#DB_PASS="${DB_PASS:-}"          # Leave empty for passwordless or prompt.
#DB_NAME="${DB_NAME:-my_schema}"
DB_HOST="XX.XX.XX.XX"
DB_USER="XXXXX"
DB_PASS="XXXXXXXXX"          # Leave empty for passwordless or prompt.
DB_NAME="XXXXXXXXX"

# List of tables to exclude from the first dump. These tables will be
# copied to staging tables later.
EXCLUDE_TABLES=("${DB_NAME}.table_with_rowid1" "${DB_NAME}.table_with_rowid2")  # <-- replace with your tables

# Output directories for the dumps
FULL_DUMP_DIR="full_dump"
STAGING_DUMP_DIR="staging_dump"

# ------------------------------------------------------------
# Additional dump configuration (as per new requirements)
# ------------------------------------------------------------
# Dump only DDL (no data) for the target schema version 8.4.0
DDL_ONLY=true
TARGET_VERSION="8.4.0"

# Compatibility options required for OCIMDS dump
COMPATIBILITY_OPTIONS=(
  "force_innodb"
  "strip_restricted_grants"
  "strip_definers"
  "skip_invalid_accounts"
  "strip_tablespaces"
  "ignore_wildcard_grants"
  "force_non_standard_fks"
)

# Performance and consistency settings
THREADS=6
CONSISTENCY=true
BYTES_PER_CHUNK="128M"

# -----------------------------------------------------------------

# Helper to build a JSON‑compatible array string for mysqlsh.
array_to_json() {
  local arr=("$@")
  local json="["
  for item in "${arr[@]}"; do
    json+="'${item}',"
  done
  json="${json%,}]"
  echo "$json"
}

exclude_json=$(array_to_json "${EXCLUDE_TABLES[@]}")

echo "=== Dumping schema '${DB_NAME}' excluding tables: ${EXCLUDE_TABLES[*]} with ddlOnly=${DDL_ONLY}, targetVersion=${TARGET_VERSION} ==="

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

exclude_json=$(array_to_json "${EXCLUDE_TABLES[@]}")
compat_json=$(array_to_json "${COMPATIBILITY_OPTIONS[@]}")

mysqlsh --user="${DB_USER}" --host="${DB_HOST}" ${DB_PASS:+--password="${DB_PASS}"} \
  --js -e "util.dumpSchemas(['${DB_NAME}'], '${FULL_DUMP_DIR}', {
    dumpOptions: {ddlOnly: ${DDL_ONLY}, targetVersion: '${TARGET_VERSION}'},
    compatibility: ${compat_json},
    threads: ${THREADS},
    consistency: ${CONSISTENCY},
    bytesPerChunk: '${BYTES_PER_CHUNK}'
  });"

echo "=== Creating staging copies and promoting 'rowid' to PK ==="

STAGING_TABLES=()
for tbl in "${EXCLUDE_TABLES[@]}"; do
  tbl=${tbl#*.}
  staging_tbl="${tbl}_staging"
  STAGING_TABLES+=("${staging_tbl}")
  echo "Processing table '${tbl}' -> staging table '${staging_tbl}'"
  mysql -h "${DB_HOST}" -u "${DB_USER}" ${DB_PASS:+-p"${DB_PASS}"} "${DB_NAME}" <<SQL
CREATE TABLE \`${staging_tbl}\` LIKE \`${tbl}\`;
INSERT INTO \`${staging_tbl}\` SELECT * FROM \`${tbl}\`;
ALTER TABLE \`${staging_tbl}\` ADD PRIMARY KEY (rowid);
SQL
done

# Helper to create qualified table names.
array_to_js_array_qualified() {
  local arr=("$@")
  local json="["
  local first=1
  for item in "${arr[@]}"; do
    if [ $first -eq 0 ]; then
      json+=","
    fi
    first=0
    # schema.table (no backticks needed unless weird chars)
    json+="\"${DB_NAME}.${item}\""
  done
  json+="]"
  echo "$json"
}

staging_json=$(array_to_js_array_qualified "${STAGING_TABLES[@]}")

echo "=== Dumping only staging tables into '${STAGING_DUMP_DIR}' ==="
mysqlsh --user="${DB_USER}" --host="${DB_HOST}" --password="${DB_PASS}" \
  --js -e "util.dumpSchemas(['${DB_NAME}'], '${STAGING_DUMP_DIR}', {includeTables: ${staging_json}});"

echo "All dumps completed. Files are in '${FULL_DUMP_DIR}' and '${STAGING_DUMP_DIR}'."

# -----------------------------------------------------------------
# Final cleanup reminder
# -----------------------------------------------------------------
if [[ ${#STAGING_TABLES[@]} -gt 0 ]]; then
  # Build a comma‑separated list of back‑ticked table names for the DROP command.
  drop_list=$(printf "\`%s\`, " "${STAGING_TABLES[@]}")
  drop_list=${drop_list%, }
  echo -e "\nAll tasks completed successfully.\nIf you wish to delete the staging tables, run the following command:\n    mysql -h '${DB_HOST}' -u '${DB_USER}' ${DB_PASS:+-p'${DB_PASS}'} '${DB_NAME}' -e \"DROP TABLE ${drop_list};\""
fi
