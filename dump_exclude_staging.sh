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
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-}"          # Leave empty for passwordless or prompt.
DB_NAME="${DB_NAME:-my_schema}"

# List of tables to exclude from the first dump. These tables will be
# copied to staging tables later.
EXCLUDE_TABLES=("table1" "table2")  # <-- replace with your tables

# Output directories for the dumps
FULL_DUMP_DIR="full_dump"
STAGING_DUMP_DIR="staging_dump"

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

echo "=== Dumping schema '${DB_NAME}' excluding tables: ${EXCLUDE_TABLES[*]} ==="

mysqlsh --uri "${DB_USER}:${DB_PASS}@${DB_HOST}" \
  --sql -e "util.dumpSchemas('${DB_NAME}', {excludeTables: ${exclude_json}, outputFolder: '${FULL_DUMP_DIR}'});"

echo "=== Creating staging copies and promoting 'rowid' to PK ==="

STAGING_TABLES=()
for tbl in "${EXCLUDE_TABLES[@]}"; do
  staging_tbl="${tbl}_staging"
  STAGING_TABLES+=("${staging_tbl}")
  echo "Processing table '${tbl}' -> staging table '${staging_tbl}'"
  mysql -h "${DB_HOST}" -u "${DB_USER}" ${DB_PASS:+-p"${DB_PASS}"} "${DB_NAME}" <<SQL
CREATE TABLE \`${staging_tbl}\` LIKE \`${tbl}\`;
INSERT INTO \`${staging_tbl}\` SELECT * FROM \`${tbl}\`;
ALTER TABLE \`${staging_tbl}\` ADD PRIMARY KEY (rowid);
SQL
done

staging_json=$(array_to_json "${STAGING_TABLES[@]}")

echo "=== Dumping only staging tables into '${STAGING_DUMP_DIR}' ==="
mysqlsh --uri "${DB_USER}:${DB_PASS}@${DB_HOST}" \
  --sql -e "util.dumpSchemas('${DB_NAME}', {includeTables: ${staging_json}, outputFolder: '${STAGING_DUMP_DIR}'});"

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
