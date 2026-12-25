#!/usr/bin/env bash
# sc-prune.sh — apply retention policy.
# On a ServerCrate vault the backup key cannot delete: run this from one trusted
# machine whose .env holds the cleanup key. https://servercrate.net/restic-retention-policy/
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=/dev/null
# shellcheck disable=SC1091  # .env is gitignored, not analyzable
set -a; . ./.env; set +a
echo "[*] Applying retention (h:${KEEP_HOURLY:-24} d:${KEEP_DAILY:-7} w:${KEEP_WEEKLY:-4} m:${KEEP_MONTHLY:-12} y:${KEEP_YEARLY:-3})"
restic forget \
  --keep-hourly  "${KEEP_HOURLY:-24}" \
  --keep-daily   "${KEEP_DAILY:-7}" \
  --keep-weekly  "${KEEP_WEEKLY:-4}" \
  --keep-monthly "${KEEP_MONTHLY:-12}" \
  --keep-yearly  "${KEEP_YEARLY:-3}" \
  --prune
echo "[✓] prune complete"
