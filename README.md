# restic-toolkit

Production-grade Restic helpers. Works with **any** Restic backend (ServerCrate, BorgBase, rsync.net, your own SFTP, S3, B2 — anywhere Restic runs).

By [ServerCrate](https://servercrate.net) — zero-knowledge encrypted Restic backup hosting.

## What's in here

- `scripts/sc-backup.sh` — opinionated backup wrapper with sane defaults (cache, exclude, hostname, tags)
- `scripts/sc-restore.sh` — restore a snapshot, by ID or the latest one of this machine, into a new folder
- `scripts/sc-restore-drill.sh` — end-to-end restore proof (backup, wipe, `check --read-data`, restore, byte-compare)
- `scripts/sc-verify.sh` — `check --read-data-subset` runner for periodic integrity verification
- `scripts/sc-prune.sh` — retention policy applier (`forget --prune` with safe defaults)
- `scripts/sc-init.sh` — creates the repository, once, with the passphrase file from `.env`
- `systemd/restic-backup@.service` + `.timer` — drop-in templated unit (one service per dataset)
- `docker/` — Dockerfile + docker-compose.yml for restic-in-a-container
- `templates/env.example` — every env var documented
- `docs/` — quickstart, restore drill

## Quick start

```bash
git clone https://github.com/servercrate/restic-toolkit
cd restic-toolkit
cp templates/env.example .env
chmod 600 .env
# Edit .env — set RESTIC_REPOSITORY, RESTIC_PASSWORD_FILE, paths, retention
sudo ./scripts/sc-init.sh   # one-time
sudo ./scripts/sc-backup.sh # backup
```

For a full walkthrough, see [docs/quickstart.md](docs/quickstart.md).

## License

MIT. Use freely. PRs welcome.
