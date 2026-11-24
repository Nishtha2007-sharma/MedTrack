#!/usr/bin/env bash
set -euo pipefail
: "${PGDATABASE:=medtrack}"
: "${PGUSER:=postgres}"
export PGDATABASE PGUSER
for file in sql/01_schema.sql sql/02_functions_triggers.sql sql/03_seed_data.sql sql/04_views_indexes.sql; do
  echo "===== Running $file ====="
  psql -v ON_ERROR_STOP=1 -f "$file"
done
echo '===== Running DBMS test cases ====='
psql -v ON_ERROR_STOP=1 -f sql/06_test_cases.sql
echo '===== Demo query: live queue ====='
psql -v ON_ERROR_STOP=1 -c 'SELECT * FROM v_live_queue ORDER BY doctor_id,token_number;'
echo 'MedTrack setup and tests completed.'
