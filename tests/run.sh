#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/home/Documents" "$TMP/home/.cache" "$TMP/out"
echo 'alpha' > "$TMP/home/Documents/notes.txt"
echo 'beta' > "$TMP/home/Documents/report.txt"
echo 'ignored' > "$TMP/home/.cache/blob.bin"
echo 'tmp' > "$TMP/home/Documents/scratch.tmp"

cat > "$TMP/manifest.toml" <<EOF
root = "$TMP/home"
manifest_path = "$TMP/out/manifest.sha256"
summary_path = "$TMP/out/summary.json"
algorithm = "sha256"
include = ["Documents"]
exclude = [".cache", "*.tmp"]
EOF

"$REPO_ROOT/bin/manifest" generate --config "$TMP/manifest.toml" >/dev/null
test -s "$TMP/out/manifest.sha256"
test -s "$TMP/out/summary.json"
grep -q 'Documents/notes.txt' "$TMP/out/manifest.sha256"
grep -q 'backup.manifest' "$TMP/out/summary.json"
if grep -q 'scratch.tmp' "$TMP/out/manifest.sha256"; then
  echo 'excluded file was included' >&2
  exit 1
fi

"$REPO_ROOT/bin/manifest" verify --config "$TMP/manifest.toml" >/dev/null
echo 'changed' >> "$TMP/home/Documents/notes.txt"
if "$REPO_ROOT/bin/manifest" verify --config "$TMP/manifest.toml" >/dev/null 2>&1; then
  echo 'tamper check did not fail' >&2
  exit 1
fi

"$REPO_ROOT/bin/manifest" summary --config "$TMP/manifest.toml" >/dev/null
echo 'tests passed'
