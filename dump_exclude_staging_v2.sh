#!/usr/bin/env bash

# ------------------------------------------------------------
# Script to dump a MySQL schema using MySQL Shell with specific
# compatibility and dump options.
# ------------------------------------------------------------

set -euo pipefail
# Disable bash history expansion to safely handle passwords containing '!' characters
set +H

# -------------------------- Configuration --------------------------
# Connection parameters can be supplied via environment variables, the
# defaults below, or command‑line arguments.
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-}"          # Leave empty for passwordless or prompt.
DB_NAME="${DB_NAME:-my_schema}"

# Usage information
show_help() {
  cat <<EOF
Usage: ${0##*/} [options]

Options:
  --host HOST         MySQL host (default: ${DB_HOST})
  --user USER         MySQL user (default: ${DB_USER})
  --password PASS     MySQL password (default: environment variable DB_PASS)
  --db DATABASE       Database name (default: ${DB_NAME})
  --help              Show this help message
EOF
}

# Parse optional arguments: --host, --user, --password, --db, --help
while [[ $# -gt 0 ]]; do
  case $1 in
    --host)      DB_HOST="$2"; shift 2;;
    --user)      DB_USER="$2"; shift 2;;
    --db)        DB_NAME="$2"; shift 2;;
    --help)      show_help; exit 0;;
    *)           echo "Unknown option: $1"; show_help; exit 1;;
  esac
done

# Validate required parameters
if [[ -z "$DB_HOST" || -z "$DB_USER" || -z "$DB_NAME" ]]; then
  echo "Error: DB_HOST, DB_USER, and DB_NAME must be set." >&2
  show_help
  exit 1
fi

# Prompt for password if not provided via environment variable
if [[ -z "$DB_PASS" ]]; then
  echo -n "Enter MySQL password for user \"$DB_USER\": "
  # -s disables echo, -r prevents backslash escapes
  read -s -r DB_PASS_INPUT
  echo
  DB_PASS="$DB_PASS_INPUT"
fi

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
