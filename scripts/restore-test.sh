#!/usr/bin/env bash
# Restore a backup into a scratch database to prove the backup works.
# It never touches the real database.
# Usage: scripts/restore-test.sh <backup-file.sql.gz> [scratch_db]
set -euo pipefail

FILE="${1:-}"
TARGET="${2:-complaints_restore_test}"
NAMESPACE="${NAMESPACE:-hostel}"
POD="${POD:-db-0}"
DB_NAME="${DB_NAME:-complaints}"
DB_USER="${DB_USER:-postgres}"

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

[ -n "$FILE" ] && [ -f "$FILE" ] || { log "ERROR: give an existing backup file"; exit 1; }
[[ "$TARGET" =~ ^[a-z_][a-z0-9_]*$ ]] || { log "ERROR: scratch db name must be lowercase letters, digits, underscore"; exit 1; }
[ "$TARGET" != "$DB_NAME" ] || { log "ERROR: refusing to restore over the real database"; exit 1; }

if [ -f "$FILE.sha256" ]; then
  ( cd "$(dirname "$FILE")" && sha256sum -c "$(basename "$FILE").sha256" ) || { log "ERROR: checksum mismatch"; exit 1; }
fi

run_psql() { kubectl -n "$NAMESPACE" exec "$POD" -- psql -U "$DB_USER" -d postgres -v ON_ERROR_STOP=1 -q -c "$1"; }

log "Creating scratch database '$TARGET'"
run_psql "DROP DATABASE IF EXISTS $TARGET"
run_psql "CREATE DATABASE $TARGET"

log "Loading $FILE"
gunzip -c "$FILE" | kubectl -n "$NAMESPACE" exec -i "$POD" -- psql -U "$DB_USER" -d "$TARGET" -v ON_ERROR_STOP=1 -q

log "Tables in the restored database:"
kubectl -n "$NAMESPACE" exec "$POD" -- psql -U "$DB_USER" -d "$TARGET" -c "\dt"
log "Complaint rows in the restored database:"
kubectl -n "$NAMESPACE" exec "$POD" -- psql -U "$DB_USER" -d "$TARGET" -t -c "SELECT count(*) FROM complaints;"
log "Restore test finished. Drop the scratch db with:"
log "  kubectl -n $NAMESPACE exec $POD -- psql -U $DB_USER -d postgres -c \"DROP DATABASE $TARGET\""
