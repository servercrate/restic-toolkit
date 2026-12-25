#!/usr/bin/env bash
# sc-restore-drill.sh — end-to-end recoverability proof.
#
# Verifies that the repository can actually give data back, not just that it is
# internally consistent. Writes a synthetic dataset, backs it up, deletes the
# source, reads every byte in the repository, restores to a clean directory, and
# confirms the restored files match the originals by SHA-256. Exits non-zero on
# any mismatch, so it is safe to run from cron, CI, or a systemd timer.
#
# This is a superset of sc-verify.sh: verify checks repository integrity; this
# proves a real restore. The synthetic dataset is disposable and never touches
# your real files.
#
# Env (from .env, with defaults):
#   DRILL_CORPUS_MB   size of the synthetic dataset in MiB (default: 256)
#   DRILL_KEEP        set to 1 to keep the scratch directory after the run
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=/dev/null
# shellcheck disable=SC1091  # .env is gitignored, not analyzable
set -a; . ./.env; set +a

CORPUS_MB="${DRILL_CORPUS_MB:-256}"
KEEP="${DRILL_KEEP:-0}"
TAG="restore-drill"

command -v restic >/dev/null 2>&1 || { echo "[!] restic not found on PATH" >&2; exit 1; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/restore-drill.XXXXXX")"
SRC="$WORK/source"
DST="$WORK/restored"
mkdir -p "$SRC/text" "$SRC/bin" "$SRC/nested/a/b/c" "$DST"
trap '[ "$KEEP" = "1" ] || rm -rf "$WORK"' EXIT

echo "[*] Restore drill on a synthetic ${CORPUS_MB} MiB corpus (disposable test data)"

echo "[*] Building synthetic dataset"
for i in $(seq 1 2000); do
  printf 'restore drill sample file %05d\n' "$i" > "$SRC/text/f_${i}.txt"
  seq 1 40 >> "$SRC/text/f_${i}.txt"
done
head -c "$(( CORPUS_MB * 1048576 / 2 ))" /dev/urandom > "$SRC/bin/blob_1.bin"
head -c "$(( CORPUS_MB * 1048576 / 4 ))" /dev/urandom > "$SRC/bin/blob_2.bin"
head -c "$(( CORPUS_MB * 1048576 / 4 ))" /dev/urandom > "$SRC/bin/blob_3.bin"
printf 'deeply nested payload\n' > "$SRC/nested/a/b/c/leaf.txt"

echo "[*] Hashing the source"
( cd "$SRC" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$WORK/source.manifest"
SRC_HASH="$(sha256sum "$WORK/source.manifest" | cut -d' ' -f1)"

echo "[*] Backing up to the repository"
restic backup "$SRC" --tag "$TAG" --host "$TAG" >/dev/null

echo "[*] Simulating data loss (deleting the source)"
rm -rf "$SRC"
[ ! -e "$SRC" ] || { echo "[!] source not removed" >&2; exit 1; }

echo "[*] Verifying every byte in the repository (check --read-data)"
restic check --read-data

echo "[*] Restoring to a clean directory"
restic restore latest --tag "$TAG" --host "$TAG" --target "$DST" >/dev/null

echo "[*] Hashing the restored files and comparing"
RESTORED_ROOT="$(find "$DST" -type d -name source | head -1)"
[ -n "$RESTORED_ROOT" ] || { echo "[!] restored source directory not found" >&2; exit 1; }
( cd "$RESTORED_ROOT" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$WORK/restored.manifest"
RES_HASH="$(sha256sum "$WORK/restored.manifest" | cut -d' ' -f1)"

if [ "$SRC_HASH" != "$RES_HASH" ]; then
  echo "[!] MISMATCH: restored data does not match the source" >&2
  echo "    source:   $SRC_HASH" >&2
  echo "    restored: $RES_HASH" >&2
  diff "$WORK/source.manifest" "$WORK/restored.manifest" | head -20 || true
  exit 1
fi

# Every run uses a new scratch path, so a retention policy would keep each drill
# snapshot forever. Keep only the newest one; the next prune frees the space.
echo "[*] Dropping older drill snapshots"
restic forget --tag "$TAG" --host "$TAG" --group-by host --keep-last 1 >/dev/null \
  || echo "[!] could not drop older drill snapshots (append-only credentials?); remove them with your maintenance credentials" >&2

echo "[✓] PASS: restored byte-for-byte, manifest $SRC_HASH"
