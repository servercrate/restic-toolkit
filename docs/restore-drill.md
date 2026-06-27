# restore-drill

A restore drill for restic repositories. It proves that a repository can give your data back, not just that bytes were uploaded.

An untested backup is a guess. This script removes the guessing. It generates a synthetic dataset, backs it up, deletes the original, verifies every byte in the repository, restores to a clean directory, and confirms the restored files match the originals by SHA-256. If a single byte is wrong, the drill fails and tells you where.

It works against any restic backend: a local path, SFTP, REST, S3, or anything else restic supports. This is the same drill ServerCrate runs on a schedule to verify customer restores. We publish it so you can verify your own backups and audit how we verify ours.

## Why restore drills matter

Most backup tooling reports storage, not recoverability. A storage meter tells you that data went somewhere. It does not tell you the data will come back intact, on a different machine, when you actually need it. The only way to know a backup works is to restore it and check the result against the original. This script does that, end to end, in one command.

## Requirements

- restic, any version with `check --read-data` and `restore --target`
- A repository you can write to, and its password

## Usage

Set the standard restic environment variables and run the script:

```sh
export RESTIC_REPOSITORY="rest:https://user:pass@host/repo"
export RESTIC_PASSWORD="your-repository-password"
./restore-drill.sh
```

Run it on a machine that is not your storage host. Recovering onto a separate, clean system is the situation that matters.

The synthetic dataset is generated locally and deleted at the end of the run. The drill never reads or touches your real files.

### Options

| Variable | Default | Effect |
| --- | --- | --- |
| `CORPUS_MB` | `256` | Size of the synthetic dataset in MiB. |
| `KEEP` | `0` | Set to `1` to keep the scratch directory after the run. |

## What it does

1. Builds a synthetic dataset of text and binary files, including nested paths.
2. Records a SHA-256 of every file.
3. Backs up the dataset to the repository.
4. Deletes the source, so the repository is the only remaining copy.
5. Runs `restic check --read-data`, which reads and verifies every byte in the repository, not only the index.
6. Restores the snapshot into a clean directory.
7. Hashes the restored files and compares them against the source.

The script exits 0 on PASS and non-zero on FAIL, so you can run it from cron or CI and alert on failure.

## Example output

```
restic restore drill
started_utc:  2026-06-26T23:40:23Z
host:         backup-verifier
restic:       restic 0.14.0 compiled with go1.19.8 on linux/amd64
corpus_size:  256 MiB (synthetic, disposable test data)
------------------------------------------------------------
[5] verify the repository (restic check --read-data)
no errors were found
check_result:  PASS
------------------------------------------------------------
[7] hash the restored files and compare
byte_for_byte: IDENTICAL
==========================================================
DRILL RESULT: PASS
source_manifest_sha256:   d31922b5e13e2003d1c2fa0f0431cdec06fb9111f7b082f5cb75c7ef4b8c5764
restored_manifest_sha256: d31922b5e13e2003d1c2fa0f0431cdec06fb9111f7b082f5cb75c7ef4b8c5764
finished_utc: 2026-06-26T23:42:50Z
==========================================================
```

The binary blobs are random, so the manifest hash differs on every run. What matters is that the source and restored hashes match each other. When they match, every restored file is identical to its original. A single flipped bit anywhere would change the hash and fail the drill.

## License

MIT. See [LICENSE](../LICENSE).
