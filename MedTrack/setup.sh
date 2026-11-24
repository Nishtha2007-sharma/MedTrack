#!/usr/bin/env bash
set -euo pipefail
python3 -m pip install -r requirements.txt
if ! command -v psql >/dev/null 2>&1; then
  echo 'PostgreSQL client (psql) was not found. Install PostgreSQL, create database medtrack, then run ./run_all.sh.'
  exit 1
fi
createdb medtrack 2>/dev/null || true
./run_all.sh
