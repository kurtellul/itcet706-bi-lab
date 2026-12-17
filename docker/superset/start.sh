#!/bin/bash
# First start: create Superset's metadata, the admin user and the warehouse connection.
set -e
if [ ! -f /app/superset_home/.initialised ]; then
  superset db upgrade
  superset fab create-admin --username "$SUPERSET_ADMIN_USER" --firstname Course --lastname Admin \
    --email admin@example.com --password "$SUPERSET_ADMIN_PASSWORD" || true
  superset init
  superset set-database-uri -d warehouse -u "$WAREHOUSE_URI" \
    || echo "Could not register the warehouse automatically: add it in Settings > Database connections."
  touch /app/superset_home/.initialised
fi
exec gunicorn --bind 0.0.0.0:8088 --workers 2 --timeout 120 "superset.app:create_app()"
