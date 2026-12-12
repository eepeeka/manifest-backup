# shellcheck shell=bash
# Flat TOML reader for the small configuration surface used by bin/manifest.

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

unquote() {
  local s
  s=$(trim "$1")
  if [[ ${s:0:1} == '"' && ${s: -1} == '"' ]]; then
    s=${s:1:${#s}-2}
  fi
  printf '%s' "$s"
}

parse_toml() {
  local file=$1 line key value item
  CFG_ROOT="$HOME"
  CFG_MANIFEST="$HOME/.local/state/manifest.sha256"
  CFG_SUMMARY="$HOME/.local/state/manifest-summary.json"
  CFG_ALGORITHM="sha256"
  INCLUDE_DIRS=()
  EXCLUDE_PATTERNS=()

  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%%#*}
    line=$(trim "$line")
    [[ -z $line ]] && continue
    [[ $line == "["* ]] && continue
    [[ $line != *=* ]] && continue

    key=$(trim "${line%%=*}")
    value=$(trim "${line#*=}")

    case $key in
      root)
        CFG_ROOT=$(unquote "$value")
        ;;
      manifest_path)
        CFG_MANIFEST=$(unquote "$value")
        ;;
      summary_path)
        CFG_SUMMARY=$(unquote "$value")
        ;;
      algorithm)
        CFG_ALGORITHM=$(unquote "$value")
        ;;
      include)
        INCLUDE_DIRS=()
        value=${value#[}
        value=${value%]}
        IFS=',' read -r -a __items <<< "$value"
        for item in "${__items[@]}"; do
          item=$(unquote "$(trim "$item")")
          [[ -n $item ]] && INCLUDE_DIRS+=("$item")
        done
        unset __items
        ;;
      exclude)
        EXCLUDE_PATTERNS=()
        value=${value#[}
        value=${value%]}
        IFS=',' read -r -a __items <<< "$value"
        for item in "${__items[@]}"; do
          item=$(unquote "$(trim "$item")")
          [[ -n $item ]] && EXCLUDE_PATTERNS+=("$item")
        done
        unset __items
        ;;
    esac
  done < "$file"
}
