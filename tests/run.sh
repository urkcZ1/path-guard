#!/usr/bin/env bash
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# shellcheck source=../lib/path_guard.sh
. "$SCRIPT_DIR/lib/path_guard.sh"

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
assert_eq() { [[ "$1" == "$2" ]] || fail "expected '$2', got '$1'"; }

PG_IGNORE_MISSING=""
path_guard_clean "/usr/bin::/usr/bin:/bin"
assert_eq "$PATH_GUARD_CLEAN" "/usr/bin:/bin"
assert_eq "$PATH_GUARD_MISSING_COUNT" "0"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/present"
path_guard_clean "$tmp/present:$tmp/missing:$tmp/present"
assert_eq "$PATH_GUARD_CLEAN" "$tmp/present:$tmp/missing"
assert_eq "$PATH_GUARD_MISSING_COUNT" "1"
assert_eq "${PATH_GUARD_MISSING_LIST[0]}" "$tmp/missing"

PG_IGNORE_MISSING="$tmp"
path_guard_clean "$tmp/present:$tmp/missing"
assert_eq "$PATH_GUARD_MISSING_COUNT" "0"
PG_IGNORE_MISSING=""

cat > "$tmp/config.toml" <<'TOML'
[path_guard]
warn_missing = false
strict = true
quiet = true
raw = true
ignore_missing = "/opt/legacy:/snap/old"
TOML
path_guard_load_config "$tmp/config.toml"
assert_eq "$PG_WARN_MISSING" "0"
assert_eq "$PG_STRICT" "1"
assert_eq "$PG_QUIET" "1"
assert_eq "$PG_RAW" "1"
assert_eq "$PG_IGNORE_MISSING" "/opt/legacy:/snap/old"

PG_RAW=1
PATH_GUARD_CLEAN="/usr/bin:/bin"
rendered="$(path_guard_render)"
assert_eq "$rendered" "/usr/bin:/bin"
printf 'ok\n'
