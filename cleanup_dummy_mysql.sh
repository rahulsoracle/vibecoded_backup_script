#!/usr/bin/env bash

# ------------------------------------------------------------
# Cleanup script for the dummy MySQL database and tables created
# by `create_dummy_mysql.sh`.
# ------------------------------------------------------------

set -euo pipefail

# -----------------------------------------------------------------
# Configuration – adjust as needed to match the credentials used in
# `create_dummy_mysql.sh`.
# -----------------------------------------------------------------
USER="XXXXX"
PASSWORD="XXXXXXXXX"
HOST="XX.XX.XX.XX"
DB_NAME="XXXXXXXXXX"

# Helper to execute a MySQL command using the same connection
exec_mysql() {
    local query="$1"
    mysql -u "$USER" -p"$PASSWORD" -h "$HOST" -e "$query"
}

echo "Starting cleanup of dummy MySQL database '${DB_NAME}'..."

# Drop all tables in the database (if the database exists).
# Using DROP DATABASE is sufficient, but we also explicitly drop tables
# to avoid any permission issues if the database cannot be dropped.
exec_mysql "USE \\`$DB_NAME\\`; SET FOREIGN_KEY_CHECKS = 0;"
TABLES=$(mysql -u "$USER" -p"$PASSWORD" -h "$HOST" -N -e "SELECT table_name FROM information_schema.tables WHERE table_schema = '\\`$DB_NAME\\`';")
for tbl in $TABLES; do
    echo "Dropping table \"$tbl\"..."
    exec_mysql "DROP TABLE IF EXISTS \\`$DB_NAME\\`.\\`$tbl\\`;"
done

# Finally drop the database itself.
exec_mysql "DROP DATABASE IF EXISTS \\`$DB_NAME\\`;"

echo "Cleanup completed. Database '${DB_NAME}' and all its tables have been removed."
