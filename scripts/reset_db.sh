#!/usr/bin/env bash
# Empties the warehouse: drops and recreates the staging, dw and marts schemas.
# Your notebooks and the Olist files are not touched. You will need to re-run your loads.
set -e
cd "$(dirname "$0")/.."
read -r -p "This deletes ALL tables in staging, dw and marts. Type yes to continue: " a
[ "$a" = "yes" ] || { echo "Cancelled."; exit 1; }
docker compose exec -T postgres sh -c 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
DROP SCHEMA IF EXISTS marts CASCADE;
DROP SCHEMA IF EXISTS dw CASCADE;
DROP SCHEMA IF EXISTS staging CASCADE;
CREATE SCHEMA staging;
CREATE SCHEMA dw;
CREATE SCHEMA marts;
SQL
echo "Done: staging, dw and marts are empty."
