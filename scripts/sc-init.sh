#!/usr/bin/env bash
# sc-init.sh — one-time Restic repo bootstrap.
# Usage: ./scripts/sc-init.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo "[!] .env missing — copy templates/env.example"; exit 1; }
# shellcheck source=/dev/null
# shellcheck disable=SC1091  # .env is gitignored, not analyzable
set -a; . ./.env; set +a
[ -n "${RESTIC_REPOSITORY:-}" ] || { echo "[!] RESTIC_REPOSITORY unset"; exit 1; }
[ -f "${RESTIC_PASSWORD_FILE:-}" ] || { echo "[!] password file missing: ${RESTIC_PASSWORD_FILE:-RESTIC_PASSWORD_FILE unset}"; exit 1; }
# the repository URL can carry a token: never print it
echo "[*] Initializing repo at $(printf '%s' "$RESTIC_REPOSITORY" | sed -E 's#://[^/@]*@#://***@#')"
restic init
restic cat config
echo "[✓] repo initialized"
