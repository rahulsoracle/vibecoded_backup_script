#!/usr/bin/env bash

# ------------------------------------------------------------
# Script to dump a MySQL schema **including data only** using MySQL Shell
# with specific compatibility and dump options.
# ------------------------------------------------------------

set -euo pipefail
# Disable bash history expansion to safely handle passwords containing '!' characters
set +H

# -------------------------- Configuration --------------------------
# Connection parameters can be supplied via environment variables, the
# defaults below, or command‑line arguments.
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-root}"
DB_PASS="${DB_PASS:-}"          # Retained for compatibility but not used; mysqlsh will prompt.
DB_NAME="${DB_NAME:-my_schema}"

show_help() {
  cat <<EOF
Usage: ${0##*/} [options]

Options:
  --host HOST         MySQL host (default: ${DB_HOST})
  --user USER         MySQL user (default: ${DB_USER})
  --db DATABASE       Database name (default: ${DB_NAME})
  --help              Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case $1 in
    --host)      DB_HOST="$2"; shift 2;;
    --user)      DB_USER="$2"; shift 2;;
    --db)        DB_NAME="$2"; shift 2;;
    --help)      show_help; exit 0;;
    *)           echo "Unknown option: $1"; show_help; exit 1;;
  esac
done

if [[ -z "$DB_HOST" || -z "$DB_USER" || -z "$DB_NAME" ]]; then
  echo "Error: DB_HOST, DB_USER, and DB_NAME must be set." >&2
  show_help
  exit 1
fi

OUTPUT_DIR="dump_output"

COMPATIBILITY_OPTIONS=(
  "force_innodb"
  "strip_restricted_grants"
  "strip_definers"
  "skip_invalid_accounts"
  "strip_tablespaces"
  "ignore_wildcard_grants"
  "force_non_standard_fks"
)

# For data‑only dump, set ddlOnly to false.
DATA_ONLY=true
TARGET_VERSION="8.4.0"
DRY_RUN=false
THREADS=6
BYTES_PER_CHUNK="128M"
CONSISTENT=true

array_to_json() {
  local arr=("$@")
  local json="["
  for item in "${arr[@]}"; do
    json+="'${item}',"
  done
  json="${json%,}]"
  echo "$json"
}

compat_json=$(array_to_json "${COMPATIBILITY_OPTIONS[@]}")

echo "=== Dumping data only for schema '${DB_NAME}' ==="

mysqlsh --user="${DB_USER}" --host="${DB_HOST}" \
  --js -e "util.dumpSchemas(['${DB_NAME}'], '${OUTPUT_DIR}', {
    dataOnly: ${DATA_ONLY},
    targetVersion: '${TARGET_VERSION}',
    dryRun: ${DRY_RUN},
    compatibility: ${compat_json},
    threads: ${THREADS},
    consistent: ${CONSISTENT},
    bytesPerChunk: '${BYTES_PER_CHUNK}'
  });"

echo "Data‑only dump completed. Files are stored in '${OUTPUT_DIR}'."
