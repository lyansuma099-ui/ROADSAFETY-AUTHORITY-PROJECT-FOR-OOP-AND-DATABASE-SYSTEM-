#!/usr/bin/env bash
# =====================================================================
# Builds the whole Road Safety Authority database from scratch.
# Usage:  ./run_all.sh [pg_user] [pg_host] [pg_port]
#   e.g.  ./run_all.sh postgres            (local connection)
#         ./run_all.sh postgres localhost 5432
# You will be asked for the PostgreSQL password if one is required.
# =====================================================================
set -euo pipefail
PGUSER_="${1:-postgres}"; PGHOST_="${2:-}"; PGPORT_="${3:-5432}"
HOSTARG=(); [ -n "$PGHOST_" ] && HOSTARG=(-h "$PGHOST_")
DIR="$(cd "$(dirname "$0")/sql" && pwd)"
run() { echo ">> $1"; psql -q -v ON_ERROR_STOP=1 -U "$PGUSER_" "${HOSTARG[@]}" -p "$PGPORT_" -d "$2" -f "$DIR/$1" 2>&1 | grep -v NOTICE || true; }

run 01_create_database.sql postgres
for f in 02_create_tables.sql 03_sample_data.sql 04_views.sql 05_indexes.sql \
         06_functions_procedures.sql 07_triggers.sql; do
    run "$f" road_safety_db
done
echo "Database road_safety_db is ready."
echo "Optional demos:  08_queries.sql  09_transactions.sql  10_testing.sql"
