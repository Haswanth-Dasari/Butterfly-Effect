#!/usr/bin/env bash
# Applies pending SQL migrations in db/migrations/*.sql in version order.
set -euo pipefail
cd "$(dirname "$0")/.."
DB="${PGDATABASE:-butterfly}"
USER_="${PGUSER:-postgres}"
HOST_="${PGHOST:-localhost}"
PORT_="${PGPORT:-5432}"
: "${PGPASSWORD:?Set PGPASSWORD first}"

P=(psql -X -v ON_ERROR_STOP=1 -h "$HOST_" -p "$PORT_" -U "$USER_" -d "$DB")
"${P[@]}" -q -f db/schema/09_migrations.sql >/dev/null

applied=0
shopt -s nullglob
for f in db/migrations/*.sql; do
  version="$(basename "$f" .sql)"
  desc="${version#*_}"
  desc="${desc//_/ }"
  hash="$(sha256sum "$f" | awk '{print $1}')"
  existing="$("${P[@]}" -t -A -c "SELECT checksum FROM schema_migrations WHERE version = '$version'")"
  if [[ -n "$existing" ]]; then
    if [[ "$existing" != "$hash" ]]; then
      echo "Checksum mismatch for $version ($existing != $hash)" >&2
      exit 1
    fi
    continue
  fi
  echo "Applying migration $version ..."
  "${P[@]}" -q --single-transaction -f "$f"
  "${P[@]}" -q -c "SELECT record_migration('$version', '$desc', '$hash')" >/dev/null
  applied=$((applied + 1))
done
echo "Migrations up to date ($applied newly applied)."
