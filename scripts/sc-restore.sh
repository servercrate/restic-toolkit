#!/usr/bin/env bash
# sc-restore.sh — guided restore from a snapshot.
# Usage: ./scripts/sc-restore.sh [snapshot-id|latest] [target-dir]
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=/dev/null
# shellcheck disable=SC1091  # .env is gitignored, not analyzable
set -a; . ./.env; set +a

SNAP="${1:-latest}"
TARGET="${2:-./restore-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$TARGET"
echo "[*] Restoring snapshot $SNAP to $TARGET"
HOST_ARGS=()
if [ "$SNAP" = latest ]; then
  # Only this machine's backups: the newest snapshot can also be another host or a restore drill.
  HOST="${BACKUP_HOST:-$(hostname -f)}"
  HOST_ARGS=(--host "$HOST")
  echo "[*] Using the newest snapshot of host $HOST"
fi
if ! restic restore "$SNAP" "${HOST_ARGS[@]}" --target "$TARGET" --verbose; then
  echo "[!] Restore failed. On a new machine, list the snapshots with 'restic snapshots' and pass an ID," >&2
  echo "    or set BACKUP_HOST in .env to the name of the old machine." >&2
  exit 1
fi
echo "[✓] restore at $TARGET"
