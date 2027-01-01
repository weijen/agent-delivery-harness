#!/usr/bin/env bash
# Verify complete parallel execution, failure propagation and worker cleanup.
# harness-sensor-depends: tests/scripts/fleet/lib/run-parts.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=tests/scripts/fleet/lib/run-parts.sh
source "$SCRIPT_DIR/lib/run-parts.sh"
TMP_DIR="$(mktemp -d)"
trap 'if [ -f "$TMP_DIR/pids" ]; then while read -r pid; do kill "$pid" 2>/dev/null || true; done <"$TMP_DIR/pids"; fi
  rm -rf "$TMP_DIR"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
first() {
  for _ in {1..100}; do
    [ ! -e "$TMP_DIR/second" ] || return 0
    /bin/sleep 0.02
  done
  return 1
}
second() { touch "$TMP_DIR/second"; }
(fleet_run_parts first second) || fail "parts did not run concurrently"

failed() { return 7; }
finished() { touch "$TMP_DIR/finished"; }
if (fleet_run_parts failed finished); then fail "part failure was ignored"; fi
[ -e "$TMP_DIR/finished" ] || fail "other parts did not finish"

sleeper() {
  exec /bin/bash -c 'printf "%s\n" "$$" >>"$1"; exec /bin/sleep 30' _ "$TMP_DIR/pids"
}
(fleet_run_parts sleeper sleeper) >"$TMP_DIR/output" 2>&1 &
supervisor=$!
for _ in {1..100}; do
  [ ! -f "$TMP_DIR/pids" ] || [ "$(wc -l <"$TMP_DIR/pids")" -lt 2 ] || break
  /bin/sleep 0.02
done
[ -f "$TMP_DIR/pids" ] && [ "$(wc -l <"$TMP_DIR/pids")" -eq 2 ] || fail "parts did not start"
kill "$supervisor"
wait "$supervisor" || true
while read -r pid; do
  if kill -0 "$pid" 2>/dev/null; then fail "interrupted part remained running"; fi
done <"$TMP_DIR/pids"
rm "$TMP_DIR/pids"
echo "Fleet part supervision checks passed"
