#!/bin/sh
# Creates PowerSync's bucket-storage user + schema inside the wger DB.
# Upstream only does this in dev (dev-postgres/initdb/03-powersync.sql), so the
# prod stack's powersync container can't log in without it.
# Runs automatically on first DB init. To apply to an existing DB (idempotent):
#   docker compose -f ~/.config/wger/compose.yaml exec db sh /docker-entrypoint-initdb.d/10-powersync.sh
set -eu
psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" \
  -v pw="$PS_STORAGE_PASSWORD" -v db="$POSTGRES_DB" <<'SQL'
SELECT 'CREATE ROLE powersync_storage LOGIN'
  WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'powersync_storage') \gexec
SELECT format('ALTER ROLE powersync_storage WITH LOGIN PASSWORD %L', :'pw') \gexec
CREATE SCHEMA IF NOT EXISTS powersync AUTHORIZATION powersync_storage;
GRANT CONNECT ON DATABASE :"db" TO powersync_storage;
SQL
