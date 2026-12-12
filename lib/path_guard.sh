# shellcheck shell=bash

# Defaults; config file and CLI flags may override these values.
PG_WARN_MISSING=1
PG_STRICT=0
PG_QUIET=0
PG_RAW=0
PG_IGNORE_MISSING=""

PATH_GUARD_CLEAN=""
PATH_GUARD_MISSING_LIST=()
PATH_GUARD_MISSING_COUNT=0

# Trim leading and trailing whitespace without external tools.
path_guard_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

# Convert common TOML boolean spellings to 1 or 0.
path_guard_bool() {
  case "${1,,}" in
    true|1|yes|on) printf '1' ;;
    false|0|no|off) printf '0' ;;
    *) printf '' ;;
  esac
}

# Remove a single pair of surrounding double quotes.
path_guard_unquote() {
  local value="$1"
  if [[ ${#value} -ge 2 && ${value:0:1} == '"' && ${value: -1} == '"' ]]; then
    value="${value:1:${#value}-2}"
  fi
  printf '%s' "$value"
}

# Read the small TOML subset used by this project.
path_guard_load_config() {
  local file="$1"
  local line key value parsed
  [[ -f "$file" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="$(path_guard_trim "$line")"
    [[ -z "$line" || "$line" == \[* ]] && continue
    [[ "$line" == *=* ]] || continue
    key="$(path_guard_trim "${line%%=*}")"
    value="$(path_guard_trim "${line#*=}")"
    case "$key" in
      warn_missing)
        parsed="$(path_guard_bool "$value")"
        if [[ -n "$parsed" ]]; then PG_WARN_MISSING="$parsed"; fi
        ;;
      strict)
        parsed="$(path_guard_bool "$value")"
        if [[ -n "$parsed" ]]; then PG_STRICT="$parsed"; fi
        ;;
      quiet)
        parsed="$(path_guard_bool "$value")"
        if [[ -n "$parsed" ]]; then PG_QUIET="$parsed"; fi
        ;;
      raw)
        parsed="$(path_guard_bool "$value")"
        if [[ -n "$parsed" ]]; then PG_RAW="$parsed"; fi
        ;;
      ignore_missing)
        PG_IGNORE_MISSING="$(path_guard_unquote "$value")"
        ;;
    esac
  done < "$file"
}

# Check a missing entry against colon-separated ignore prefixes.
path_guard_is_ignored() {
  local entry="$1"
  local prefix
  local -a prefixes
  [[ -n "$PG_IGNORE_MISSING" ]] || return 1
  IFS=':' read -r -a prefixes <<< "$PG_IGNORE_MISSING"
  for prefix in "${prefixes[@]}"; do
    [[ -n "$prefix" ]] || continue
    if [[ "$entry" == "$prefix"* ]]; then
      return 0
    fi
  done
  return 1
}

# Populate PATH_GUARD_CLEAN and missing-directory globals.
path_guard_clean() {
  local input="$1"
  local entry previous
  local out=""
  local duplicate
  local -a parts seen
  PATH_GUARD_CLEAN=""
  PATH_GUARD_MISSING_LIST=()
  PATH_GUARD_MISSING_COUNT=0
  IFS=':' read -r -a parts <<< "$input"
  for entry in "${parts[@]}"; do
    [[ -n "$entry" ]] || continue
    duplicate=0
    for previous in "${seen[@]}"; do
      if [[ "$previous" == "$entry" ]]; then
        duplicate=1
        break
      fi
    done
    if [[ "$duplicate" -eq 1 ]]; then
      continue
    fi
    seen+=("$entry")
    if [[ -z "$out" ]]; then
      out="$entry"
    else
      out="$out:$entry"
    fi
    if [[ ! -d "$entry" ]] && ! path_guard_is_ignored "$entry"; then
      PATH_GUARD_MISSING_LIST+=("$entry")
      PATH_GUARD_MISSING_COUNT=$((PATH_GUARD_MISSING_COUNT + 1))
    fi
  done
  PATH_GUARD_CLEAN="$out"
}

# Print warnings unless quiet mode is active.
path_guard_report_missing() {
  local missing
  if [[ "$PG_WARN_MISSING" -ne 1 || "$PG_QUIET" -eq 1 ]]; then
    return 0
  fi
  for missing in "${PATH_GUARD_MISSING_LIST[@]}"; do
    printf 'path-guard: missing directory: %s\n' "$missing" >&2
  done
}

# Render either a raw PATH value or a profile-ready export line.
path_guard_render() {
  if [[ "$PG_RAW" -eq 1 ]]; then
    printf '%s\n' "$PATH_GUARD_CLEAN"
  else
    printf 'export PATH="%s"\n' "$PATH_GUARD_CLEAN"
  fi
}
