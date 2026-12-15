#!/usr/bin/env bash
# Builds the whole database. Usage: ./run.sh [mysql user]   (asks for your MySQL password once)
set -euo pipefail
cd "$(dirname "$0")"
MYSQL_USER="${1:-root}"
for f in DimVendor DimStore DimProduct FactSales_Realistic_2FY; do
  [ -f "data/$f.csv" ] || { echo "Missing data/$f.csv. See the Data section of the README."; exit 1; }
done
echo "If the load is refused, run once as an admin: SET GLOBAL local_infile = 1;"
cat sql/01_schema.sql sql/02_load.sql sql/03_quality_checks.sql sql/04_views.sql sql/05_analysis.sql \
  | mysql --local-infile=1 --table -u "$MYSQL_USER" -p
