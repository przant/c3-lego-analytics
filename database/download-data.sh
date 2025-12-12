#!/bin/bash
# Download and load Lego dataset during database initialization
# This script runs FIRST - it creates tables and loads data

set -e  # Exit on error
set -u  # Exit on undefined variable

echo "=================================================="
echo "Downloading Lego dataset from GitHub..."
echo "=================================================="

# Download the Lego SQL file
# This file contains CREATE TABLE statements AND data
LEGO_SQL_URL="https://raw.githubusercontent.com/neondatabase/postgres-sample-dbs/main/lego.sql"
TEMP_FILE="/tmp/lego_data.sql"

curl -f -L -o "$TEMP_FILE" "$LEGO_SQL_URL"

if [ ! -f "$TEMP_FILE" ]; then
    echo "ERROR: Failed to download Lego dataset"
    exit 1
fi

echo "Download complete. File size: $(du -h $TEMP_FILE | cut -f1)"
echo "=================================================="
echo "Loading schema and data into PostgreSQL..."
echo "=================================================="

# Load the data using psql
# The lego.sql file contains both CREATE TABLE and INSERT statements
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" < "$TEMP_FILE"

echo "=================================================="
echo "Verifying data load..."
echo "=================================================="

# Verify data loaded
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    SELECT 'lego_colors' as table_name, COUNT(*) as row_count FROM lego_colors
    UNION ALL
    SELECT 'lego_themes', COUNT(*) FROM lego_themes
    UNION ALL
    SELECT 'lego_sets', COUNT(*) FROM lego_sets
    UNION ALL
    SELECT 'lego_parts', COUNT(*) FROM lego_parts
    UNION ALL
    SELECT 'lego_inventories', COUNT(*) FROM lego_inventories
    UNION ALL
    SELECT 'lego_inventory_parts', COUNT(*) FROM lego_inventory_parts
    ORDER BY table_name;
EOSQL

echo "=================================================="
echo "✅ Lego schema and data loaded successfully!"
echo "=================================================="

# Cleanup
rm -f "$TEMP_FILE"