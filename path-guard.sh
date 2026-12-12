#!/usr/bin/env bash
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=lib/path_guard.sh
. "$SCRIPT_DIR/lib/path_guard.sh"

CONFIG="$SCRIPT_DIR/config/path-guard.toml"
CLI_STRICT=""
CLI_QUIET=""
CLI_RAW=""

usage() {
  cat <<'USAGE'
Usage: path-guard.sh [options]

Deduplicate PATH entries and report missing directories.

Options:
  --config FILE   Read TOML settings from FILE.
  --strict        Exit 3 when a non-ignored directory is missing.
  --quiet         Suppress missing-directory warnings.
  --raw           Print only the cleaned PATH value.
  -h, --help      Show this help text.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --config)
      if [[ $# -lt 2 ]]; then
        printf 'path-guard: --config needs a file\n' >&2
        exit 2
      fi
      CONFIG="$2"
      shift 2
      ;;
    --strict)
      CLI_STRICT=1
      shift
      ;;
    --quiet)
      CLI_QUIET=1
      shift
      ;;
    --raw)
      CLI_RAW=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'path-guard: unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

path_guard_load_config "$CONFIG"
if [[ -n "$CLI_STRICT" ]]; then PG_STRICT=1; fi
if [[ -n "$CLI_QUIET" ]]; then PG_QUIET=1; fi
if [[ -n "$CLI_RAW" ]]; then PG_RAW=1; fi

path_guard_clean "${PATH:-}"
path_guard_report_missing

if [[ "$PG_STRICT" -eq 1 && "$PATH_GUARD_MISSING_COUNT" -gt 0 ]]; then
  exit 3
fi

path_guard_render
