#!/bin/bash

# Script to create a MySQL database with 5 tables and populate them with dummy data.
#
# Requirements:
# - Two tables have a column named `rowid` which is AUTO_INCREMENT, UNIQUE, but NOT a PRIMARY KEY.
#   These tables have no primary key at all.
# - The remaining three tables have a primary key column.
# - Each table contains 5 rows of dummy data.
#
# Adjust the MySQL connection parameters (USER, PASSWORD, HOST) as needed.

# MySQL connection configuration (modify as appropriate)
USER="XXXXX"
HOST="XX.XX.XX.XX"
DB_NAME="XXXXXXXXXX"

exec_mysql() {
    local query="$1"
    # Use -p without a password to let the MySQL client prompt for it securely
    mysql -u "$USER" -p -h "$HOST" -e "$query"
}

# Create database
exec_mysql "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;"

# Use the newly created database for subsequent commands
# Use -p without specifying the password so mysql will prompt for it
MYSQL_OPTS="-u $USER -p -h $HOST $DB_NAME"

# Table definitions
TABLES_SQL="
CREATE TABLE IF NOT EXISTS table_with_rowid1 (
    rowid INT AUTO_INCREMENT UNIQUE,
    col1 VARCHAR(50),
    col2 INT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS table_with_rowid2 (
    rowid INT AUTO_INCREMENT UNIQUE,
    colA VARCHAR(50),
    colB DATE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS table_with_pk1 (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50),
    age INT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS table_with_pk2 (
    id INT AUTO_INCREMENT PRIMARY KEY,
    description TEXT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS table_with_pk3 (
    id INT AUTO_INCREMENT PRIMARY KEY,
    value DECIMAL(10,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
"

mysql $MYSQL_OPTS -e "$TABLES_SQL"

# Insert dummy data (5 rows per table)
INSERT_SQL="
INSERT INTO table_with_rowid1 (col1, col2) VALUES
    ('Alpha', 10),
    ('Beta', 20),
    ('Gamma', 30),
    ('Delta', 40),
    ('Epsilon', 50);

INSERT INTO table_with_rowid2 (colA, colB) VALUES
    ('Item1', '2023-01-01'),
    ('Item2', '2023-02-01'),
    ('Item3', '2023-03-01'),
    ('Item4', '2023-04-01'),
    ('Item5', '2023-05-01');

INSERT INTO table_with_pk1 (name, age) VALUES
    ('John', 28),
    ('Jane', 32),
    ('Bob', 45),
    ('Alice', 23),
    ('Eve', 37);

INSERT INTO table_with_pk2 (description) VALUES
    ('First description'),
    ('Second description'),
    ('Third description'),
    ('Fourth description'),
    ('Fifth description');

INSERT INTO table_with_pk3 (value) VALUES
    (123.45),
    (67.89),
    (10.00),
    (250.75),
    (99.99);
"

mysql $MYSQL_OPTS -e "$INSERT_SQL"

echo "Database '$DB_NAME' and tables created with dummy data successfully."
