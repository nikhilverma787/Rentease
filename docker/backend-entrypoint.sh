#!/usr/bin/env bash
set -euo pipefail

rm -f /rails/tmp/pids/server.pid

echo "Waiting for PostgreSQL at ${RENTEASE_DB_HOST:-postgres}:${RENTEASE_DB_PORT:-5432}..."
until pg_isready -h "${RENTEASE_DB_HOST:-postgres}" -p "${RENTEASE_DB_PORT:-5432}" -U "${RENTEASE_OWNER_DB_USER:-rails}" >/dev/null 2>&1; do
  sleep 1
done

echo "Ensuring non-owner RLS role exists..."
PGPASSWORD="${RENTEASE_OWNER_DB_PASSWORD:-password}" psql \
  -h "${RENTEASE_DB_HOST:-postgres}" \
  -p "${RENTEASE_DB_PORT:-5432}" \
  -U "${RENTEASE_OWNER_DB_USER:-rails}" \
  -d postgres \
  -c "DO \$\$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '${RENTEASE_APP_DB_USER:-rentease_app}') THEN CREATE ROLE ${RENTEASE_APP_DB_USER:-rentease_app} WITH LOGIN PASSWORD '${RENTEASE_DB_PASSWORD:-rentease_app_dev_password}' NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS; END IF; END \$\$;" >/dev/null

if [ "${RUN_DB_PREPARE:-false}" = "true" ]; then
  echo "Preparing database, running migrations, and granting RLS app role permissions..."
  sed -i '/^SET transaction_timeout = 0;/d' /rails/db/structure.sql 2>/dev/null || true
  bundle exec rails db:prepare
  echo "Seeding RentEase baseline data..."
  bundle exec rails db:seed
fi

exec "$@"
