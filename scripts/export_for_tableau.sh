#!/usr/bin/env bash
# Save vw_sales as a tab-separated file for Tableau Public, which cannot connect to MySQL.
# Usage: ./scripts/export_for_tableau.sh [mysql user]
set -euo pipefail
cd "$(dirname "$0")/.."
mysql -u "${1:-root}" -p -B -e "SELECT * FROM pharmacy_sales.vw_sales ORDER BY invoice_no" > data/vw_sales.tsv
echo "Saved data/vw_sales.tsv"
