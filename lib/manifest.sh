# shellcheck shell=bash
# Manifest generation and verification helpers.

expand_path() {
  local p=$1
  if [[ $p == "~" ]]; then
    printf '%s' "$HOME"
  elif [[ $p == "~/"* ]]; then
    printf '%s/%s' "$HOME" "${p#~/}"
  else
    printf '%s' "$p"
  fi
}

hash_file() {
  local file=$1
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file" | awk '{print $1}'
  else
    return 1
  fi
}

is_excluded() {
  local rel=$1 pat base
  base=${rel##*/}
  for pat in "${EXCLUDE_PATTERNS[@]}"; do
    if [[ $rel == $pat || $rel == "$pat"/* || $rel == */"$pat" || $rel == */"$pat"/* || $base == $pat ]]; then
      return 0
    fi
  done
  return 1
}

is_included() {
  local rel=$1 inc
  if [[ ${#INCLUDE_DIRS[@]} -eq 0 ]]; then
    return 0
  fi
  for inc in "${INCLUDE_DIRS[@]}"; do
    if [[ $rel == $inc || $rel == "$inc"/* ]]; then
      return 0
    fi
  done
  return 1
}

collect_files() {
  local root=$1 abs rel
  while IFS= read -r -d '' abs; do
    rel=${abs#"$root"/}
    if is_included "$rel" && ! is_excluded "$rel"; then
      printf '%s\0' "$abs"
    fi
  done < <(find "$root" -type f -print0)
}

write_manifest() {
  local root=$1 out=$2 tmp hash rel abs
  tmp=$(mktemp "${TMPDIR:-/tmp}/manifest.XXXXXX") || return 1
  while IFS= read -r -d '' abs; do
    hash=$(hash_file "$abs") || { rm -f "$tmp"; return 1; }
    rel=${abs#"$root"/}
    printf '%s  %s\n' "$hash" "$rel"
  done < <(collect_files "$root") | LC_ALL=C sort -k2 > "$tmp"
  mv "$tmp" "$out"
}

verify_manifest() {
  local manifest=$1 root=$2 line expected rel actual issues=0 total=0
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -z $line ]] && continue
    expected=${line%%  *}
    rel=${line#*  }
    total=$((total + 1))
    if [[ ! -f "$root/$rel" ]]; then
      printf 'missing  %s\n' "$rel" >&2
      issues=$((issues + 1))
      continue
    fi
    actual=$(hash_file "$root/$rel") || {
      printf 'unreadable %s\n' "$rel" >&2
      issues=$((issues + 1))
      continue
    }
    if [[ $actual != "$expected" ]]; then
      printf 'mismatch %s\n' "$rel" >&2
      issues=$((issues + 1))
    fi
  done < "$manifest"
  printf 'checked %d files, %d issue(s)\n' "$total" "$issues"
  [[ $issues -eq 0 ]]
}

emit_summary() {
  local root=$1 manifest=$2 count=$3 issues=$4 out=$5
  mkdir -p "$(dirname "$out")"
  cat > "$out" <<EOF
{
  "event": "backup.manifest",
  "generated_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "root": "$root",
  "manifest": "$manifest",
  "files": $count,
  "issues": $issues
}
EOF
}
