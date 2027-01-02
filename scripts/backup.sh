#!/usr/bin/env bash
# Backup the hostel Postgres database that runs in Kubernetes.
# Usage: scripts/backup.sh [backup_dir] [keep]
#   backup_dir  where dumps go (default ./backups)
#   keep        how many backups to keep (default 7)
# Environment overrides: NAMESPACE, POD, DB_NAME, DB_USER
set -euo pipefail

BACKUP_DIR="${1:-./backups}"
KEEP="${2:-7}"
NAMESPACE="${NAMESPACE:-hostel}"
POD="${POD:-db-0}"
DB_NAME="${DB_NAME:-complaints}"
DB_USER="${DB_USER:-postgres}"

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

command -v kubectl >/dev/null 2>&1 || { log "ERROR: kubectl not found"; exit 1; }
[[ "$KEEP" =~ ^[0-9]+$ ]] && [ "$KEEP" -ge 1 ] || { log "ERROR: keep must be a number >= 1"; exit 1; }

mkdir -p "$BACKUP_DIR"
stamp="$(date '+%Y%m%d-%H%M%S')"
file="$BACKUP_DIR/${DB_NAME}-${stamp}.sql.gz"
tmp="${file}.partial"
trap 'rm -f "$tmp"' EXIT

log "Dumping database '$DB_NAME' from $NAMESPACE/$POD"
# pipefail makes the whole line fail if kubectl or pg_dump fails
kubectl -n "$NAMESPACE" exec "$POD" -- pg_dump -U "$DB_USER" -d "$DB_NAME" --no-owner | gzip -9 > "$tmp"

if [ ! -s "$tmp" ]; then
  log "ERROR: dump is empty"
  exit 1
fi
gzip -t "$tmp" || { log "ERROR: dump is not a valid gzip file"; exit 1; }

mv "$tmp" "$file"
( cd "$BACKUP_DIR" && sha256sum "$(basename "$file")" > "$(basename "$file").sha256" )
log "Backup written: $file ($(wc -c < "$file") bytes)"

# Rotation: keep only the newest $KEEP backups
count=0
while IFS= read -r old; do
  count=$((count + 1))
  if [ "$count" -gt "$KEEP" ]; then
    rm -f -- "$old" "$old.sha256"
    log "Removed old backup: $old"
  fi
done < <(ls -1t "$BACKUP_DIR/${DB_NAME}"-*.sql.gz 2>/dev/null || true)

log "Done. Backups kept: $(ls -1 "$BACKUP_DIR/${DB_NAME}"-*.sql.gz 2>/dev/null | wc -l)"
