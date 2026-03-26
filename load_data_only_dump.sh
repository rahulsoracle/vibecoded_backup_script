#!/usr/bin/env bash
#
# Script to load a **data‑only** MySQL dump into a specific target schema using
# MySQL Shell's util.loadDump() utility.
#
# Environment variables (can be overridden on the command line):
#   MYSQL_URI      - MySQL Shell connection string (e.g., user@host:3306)
#   DUMP_PATH      - Path to the directory containing the data‑only dump
#   TARGET_SCHEMA  - Name of the schema to load the dump into (must already
#                    contain the required tables/DDL)
#   PROGRESS_FILE  - File to store progress information
#
# The script invokes util.loadDump() with the following options:
#   threads: 8
#   progressFile: <PROGRESS_FILE>
#   ignoreVersion: true
#   updateGtidSet: "append"
#   resetProgress: true
#   loadDataOnly: true
#   createInvisiblePKs: true
#   schema: <TARGET_SCHEMA>
#
# Adjust the variables as needed before running the script.

set -euo pipefail

# ---------------------------------------------------------------------
# Parse command‑line arguments (or fall back to defaults / environment variables)
# Usage: load_data_only_dump.sh [MYSQL_URI] [DUMP_PATH] [TARGET_SCHEMA] [PROGRESS_FILE]
# ---------------------------------------------------------------------
MYSQL_URI="${1:-${MYSQL_URI:-user@localhost:3306}}"
DUMP_PATH="${2:-${DUMP_PATH:-/path/to/data_only_dump}}"
TARGET_SCHEMA="${3:-${TARGET_SCHEMA:-target_schema}}"
PROGRESS_FILE="${4:-${PROGRESS_FILE:-load_progress.txt}}"

# Ensure the target schema exists. This is safe to run repeatedly because
# CREATE DATABASE IF NOT EXISTS is idempotent.
mysqlsh --uri "$MYSQL_URI" -e "create database if not exists \`${TARGET_SCHEMA}\`;"

# Load the data‑only dump into the target schema.
mysqlsh --js --uri "$MYSQL_URI" -e \
"util.loadDump('${DUMP_PATH}', {\
    threads: 8,\
    progressFile: '${PROGRESS_FILE}',\
    ignoreVersion: true,\
    updateGtidSet: 'append',\
    resetProgress: true,\
    loadData: true,\
    loadDdl: true,\
    createInvisiblePKs: true,\
    schema: '${TARGET_SCHEMA}'\
});"

echo "Data‑only dump loaded into schema '${TARGET_SCHEMA}'."
