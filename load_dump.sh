#!/usr/bin/env bash
#
# Script to load a MySQL dump into a specific target schema using MySQL Shell's
# util.loadDump() utility.
#
# Environment variables (can be overridden before invoking the script):
#   MYSQL_URI      - MySQL Shell connection string (e.g., user@host:3306)
#   DUMP_PATH      - Path to the directory containing the dump
#   TARGET_SCHEMA  - Name of the schema to load the dump into
#   PROGRESS_FILE  - File to store progress information
#
# The script invokes util.loadDump() with the following options:
#   threads: 8
#   progressFile: <PROGRESS_FILE>
#   ignoreVersion: true
#   updateGtidSet: "append"
#   resetProgress: true
#   dryRun: true
#   schema: <TARGET_SCHEMA>
#
# Adjust the variables as needed before running the script.

set -euo pipefail

# Parse command‑line arguments (or fall back to defaults / environment variables)
# Usage: load_dump.sh [MYSQL_URI] [DUMP_PATH] [TARGET_SCHEMA] [PROGRESS_FILE]
# If an argument is omitted, the script will use the corresponding environment
# variable if set, otherwise a sensible default.

MYSQL_URI="${1:-${MYSQL_URI:-user@localhost:3306}}"
DUMP_PATH="${2:-${DUMP_PATH:-/path/to/dump}}"
TARGET_SCHEMA="${3:-${TARGET_SCHEMA:-target_schema}}"
PROGRESS_FILE="${4:-${PROGRESS_FILE:-load_progress.txt}}"

# Ensure the target schema exists. This is safe to run repeatedly because
# CREATE DATABASE IF NOT EXISTS is idempotent.
mysqlsh --uri "$MYSQL_URI" -e "create database if not exists \`${TARGET_SCHEMA}\`;"

# Load the dump into the target schema.
mysqlsh --js --uri "$MYSQL_URI" -e \
"util.loadDump('${DUMP_PATH}', {\
    threads: 8,\
    progressFile: '${PROGRESS_FILE}',\
    ignoreVersion: true,\
    updateGtidSet: 'append',\
    resetProgress: true,\
    dryRun: true,\
    loadDdl: true,\
    createInvisiblePKs: true,\
    schema: '${TARGET_SCHEMA}'\
});"

echo "Database '${TARGET_SCHEMA}' ensured and util.loadDump executed (dryRun)."
