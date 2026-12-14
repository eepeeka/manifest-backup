# manifest-backup

Backup manifests for home directories. `bin/manifest` walks a configured tree, writes a sorted SHA-256 manifest, and can verify a later copy against it. A small JSON payload is written alongside the manifest for downstream automation.

## Quick start

```sh
cp config/manifest.toml ~/.config/manifest.toml
bin/manifest generate --config ~/.config/manifest.toml
bin/manifest verify --config ~/.config/manifest.toml
```

The default config lives in `config/manifest.toml`; pass `--config` to use another file. Paths accept a leading `~`.

## Commands and flags

| Flag / command | Meaning |
| --- | --- |
| `generate` | Scan the root and write the manifest and summary. Default command. |
| `verify` | Re-hash files and compare them with the manifest. |
| `summary` | Print the JSON summary for the current manifest. |
| `--config FILE` | TOML config path. |
| `--root DIR` | Override the configured scan root. |
| `--manifest FILE` | Override the manifest path. |
| `--summary FILE` | Override the summary path. |
| `-h`, `--help` | Show usage. |

Exit codes: `0` success, `1` verification differences, `2` usage or missing file error.

## Config shape

```toml
root = "~"
manifest_path = "~/.local/state/manifest.sha256"
summary_path = "~/.local/state/manifest-summary.json"
algorithm = "sha256"
include = ["Documents", "Projects"]
exclude = [".cache", ".git", "*.tmp"]
```

Only a flat TOML subset is read: scalar strings and one-line string arrays.

## Sample output

```text
$ bin/manifest generate
wrote /home/me/.local/state/manifest.sha256 (42 files)

$ bin/manifest verify
checked 42 files, 0 issue(s)
```

The summary file is valid JSON and records the event name, timestamp, root, manifest path, file count, and issue count.

## Tests

```sh
tests/run.sh
```

Tests cover generation, exclusion rules, verification, and tamper detection.
