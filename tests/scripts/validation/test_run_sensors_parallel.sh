#!/usr/bin/env bash
# Miniature parallel runner contract for run-sensors.sh.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TMP="$(mktemp -d)"
interrupt_runner=""
stop_interrupt_runner() {
  if [ -n "$interrupt_runner" ]; then
    if kill -0 "$interrupt_runner" 2>/dev/null; then
      kill -TERM "$interrupt_runner" 2>/dev/null || true
    fi
    wait "$interrupt_runner" 2>/dev/null || true
    interrupt_runner=""
  fi
}
cleanup() {
  local status=$?
  trap - EXIT
  stop_interrupt_runner
  rm -rf "$TMP"
  exit "$status"
}
trap cleanup EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
assert_process_reaped() {
  local pid="$1" label="$2" state
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    if ! kill -0 "$pid" 2>/dev/null; then return 0; fi
    state="$(ps -o stat= -p "$pid" 2>/dev/null || true)"
    [[ "$state" == Z* ]] || fail "$label remains running: $pid"
    sleep 0.05
  done
  fail "$label was not reaped: $pid"
}

FIX="${TMP}/fixture-repo"
mkdir -p "${FIX}/scripts/lib" "${FIX}/scripts/validation" "${FIX}/tests/scripts"
cp "${ROOT}/scripts/run-sensors.sh" "${FIX}/scripts/"
cp "${ROOT}/scripts/lib/test-budget-lib.sh" "${FIX}/scripts/lib/"
cp "${ROOT}/scripts/validation/run-sensors.sh" \
  "${ROOT}/scripts/validation/affected-sensors.sh" "${FIX}/scripts/validation/"
[ -f "${ROOT}/scripts/lib/trace-lib.sh" ] && cp "${ROOT}/scripts/lib/trace-lib.sh" "${FIX}/scripts/lib/"

cat >"${FIX}/tests/scripts/test_pass.sh" <<'SH'
#!/usr/bin/env bash
printf 'pass output\n'
printf '%s\n' "$TMPDIR" >"${PARALLEL_MARK:?}/pass.tmp"
touch "${PARALLEL_MARK:?}/pass"
exit 0
SH
cat >"${FIX}/tests/scripts/test_fail.sh" <<'SH'
#!/usr/bin/env bash
printf 'failure cause\n' >&2
printf '%s\n' "$TMPDIR" >"${PARALLEL_MARK:?}/fail.tmp"
touch "${PARALLEL_MARK:?}/fail"
exit 9
SH
cat >"${FIX}/tests/scripts/test_hang.sh" <<'SH'
#!/usr/bin/env bash
printf 'hang output\n'
printf '%s\n' "$TMPDIR" >"${PARALLEL_MARK:?}/hang.tmp"
printf '%s\n' "$$" >"${PARALLEL_MARK:?}/hang.pid"
ps -o pgid= -p "$$" | tr -d ' ' >"${PARALLEL_MARK:?}/hang.pgid"
touch "${PARALLEL_MARK:?}/hang"
(trap '' TERM; exec sleep 5) &
printf '%s\n' "$!" >"${PARALLEL_MARK:?}/hang.resistant.pid"
sleep 5 &
printf '%s\n' "$!" >"${PARALLEL_MARK:?}/hang.sleep.pid"
wait
exit 0
SH
cat >"${FIX}/tests/scripts/test_after.sh" <<'SH'
#!/usr/bin/env bash
touch "${PARALLEL_MARK:?}/after"
SH
cat >"${FIX}/tests/scripts/test_z_after.sh" <<'SH'
#!/usr/bin/env bash
touch "${PARALLEL_MARK:?}/after"
SH

git -C "$FIX" init -q -b main
git -C "$FIX" config user.name t
git -C "$FIX" config user.email t@example.invalid
git -C "$FIX" add -A
git -C "$FIX" commit -q -m base
git -C "$FIX" update-ref refs/remotes/origin/main HEAD
git -C "$FIX" checkout -q -b feature/issue-669-fixture

export PARALLEL_MARK="${TMP}/markers"
mkdir -p "$PARALLEL_MARK"
run() { (cd "$FIX" && env -u HARNESS_TEST_ACTIVE HARNESS_SENSOR_TEST_TIMEOUT=1 "$@"); }

set +e
out="$(run env HARNESS_SENSOR_CONCURRENCY=3 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_pass.sh,tests/scripts/test_fail.sh,tests/scripts/test_hang.sh,tests/scripts/test_z_after.sh' --diff HEAD 2>&1)"
rc=$?
set -e
[ "$rc" = 1 ] || fail "concurrent pass/fail/hang run must fail the whole run (got $rc)"
grep -q '^PASS tests/scripts/test_pass.sh$' <<<"$out" || { printf '%s\n' "$out"; fail "passing sensor result missing"; }
grep -q '^FAIL tests/scripts/test_fail.sh$' <<<"$out" || fail "failing sensor result missing"
grep -q 'TIMEOUT.*test_hang.sh' <<<"$out" || { printf '%s\n' "$out"; fail "hanging sensor lacks a clear per-test timeout"; }
grep -q 'failure cause' <<<"$out" || fail "failed sensor output was not included"
grep -q 'hang output' <<<"$out" || fail "hanging sensor output was not grouped"
[ -f "$PARALLEL_MARK/pass" ] && [ -f "$PARALLEL_MARK/fail" ] && [ -f "$PARALLEL_MARK/hang" ] \
  || fail "not every selected sensor started"
[ -f "$PARALLEL_MARK/after" ] || fail "sensor after failures/timeouts did not run"
assert_output_block() {
  local sensor="$1" content="$2"
  awk -v sensor="$sensor" -v content="$content" '
    $0 == "OUTPUT BEGIN " sensor { in_block=1; next }
    $0 == "OUTPUT END " sensor { in_block=0 }
    in_block && $0 == content { found=1 }
    END { exit !found }
  ' <<<"$out"
}
assert_output_block tests/scripts/test_pass.sh 'pass output' \
  || fail "passing test output was not printed in its own block"
assert_output_block tests/scripts/test_fail.sh 'failure cause' \
  || fail "failed test output was not printed in its own block"
assert_output_block tests/scripts/test_hang.sh 'hang output' \
  || fail "timed-out test output was not printed in its own block"
pass_tmp="$(cat "$PARALLEL_MARK/pass.tmp")"
fail_tmp="$(cat "$PARALLEL_MARK/fail.tmp")"
hang_tmp="$(cat "$PARALLEL_MARK/hang.tmp")"
[ "$pass_tmp" != "$fail_tmp" ] && [ "$pass_tmp" != "$hang_tmp" ] && [ "$fail_tmp" != "$hang_tmp" ] \
  || fail "concurrent sensors did not receive isolated temporary directories"
hang_pid="$(cat "$PARALLEL_MARK/hang.pid")"
hang_pgid="$(cat "$PARALLEL_MARK/hang.pgid")"
[ "$hang_pgid" = "$hang_pid" ] || fail "sensor does not run in its own process group"
hang_sleep_pid="$(cat "$PARALLEL_MARK/hang.sleep.pid")"
assert_process_reaped "$hang_pid" "timed-out sensor"
assert_process_reaped "$hang_sleep_pid" "timed-out sensor child"
assert_process_reaped "$(cat "$PARALLEL_MARK/hang.resistant.pid")" "TERM-resistant timed-out sensor child"

cat >"${FIX}/tests/scripts/test_overlap_a.sh" <<'SH'
#!/usr/bin/env bash
exec bash "$(dirname "$0")/overlap_helper.sh"
SH
cat >"${FIX}/tests/scripts/test_overlap_b.sh" <<'SH'
#!/usr/bin/env bash
exec bash "$(dirname "$0")/overlap_helper.sh"
SH
cat >"${FIX}/tests/scripts/test_overlap_c.sh" <<'SH'
#!/usr/bin/env bash
exec bash "$(dirname "$0")/overlap_helper.sh"
SH
cat >"${FIX}/tests/scripts/overlap_helper.sh" <<'SH'
#!/usr/bin/env bash
lock="${PARALLEL_MARK:?}/overlap.lock"
while ! (set -o noclobber; : >"$lock") 2>/dev/null; do sleep 0.01; done
active_file="$PARALLEL_MARK/overlap.active"
max_file="$PARALLEL_MARK/overlap.max"
active="$(cat "$active_file" 2>/dev/null || printf '0')"
active=$((active + 1))
printf '%s\n' "$active" >"$active_file"
max="$(cat "$max_file" 2>/dev/null || printf '0')"
[ "$active" -le "$max" ] || printf '%s\n' "$active" >"$max_file"
rm "$lock"
sleep 0.2
while ! (set -o noclobber; : >"$lock") 2>/dev/null; do sleep 0.01; done
active="$(cat "$active_file")"
printf '%s\n' "$((active - 1))" >"$active_file"
rm "$lock"
SH
git -C "$FIX" add tests/scripts/test_overlap_a.sh tests/scripts/test_overlap_b.sh \
  tests/scripts/test_overlap_c.sh tests/scripts/overlap_helper.sh
git -C "$FIX" commit -q -m overlap-fixtures
rm -f "$PARALLEL_MARK/overlap.active" "$PARALLEL_MARK/overlap.max" \
  "$PARALLEL_MARK/overlap-a" "$PARALLEL_MARK/overlap-b" "$PARALLEL_MARK/overlap-active" "$PARALLEL_MARK/overlap-observed"
mkdir "$TMP/bin"
cat >"$TMP/bin/getconf" <<'SH'
#!/usr/bin/env bash
[[ "$1" == _NPROCESSORS_ONLN && -n "$TEST_CORES" ]] || exit 1
printf '%s\n' "$TEST_CORES"
SH
chmod +x "$TMP/bin/getconf"
check_default() {
  local output
  output="$(run env -u HARNESS_SENSOR_CONCURRENCY PATH="$TMP/bin:$PATH" TEST_CORES="$1" \
    HARNESS_SENSOR_TEST_TIMEOUT=2 ./scripts/run-sensors.sh green --declared "$3" --diff HEAD 2>&1)" \
    || fail "default run failed: $output"
  grep -Fxq "Sensor concurrency: $2" <<<"$output" || fail "unexpected limit for ${1:-unavailable} cores: $output"
}
check_default 5 2 'tests/scripts/test_overlap_a.sh,tests/scripts/test_overlap_b.sh,tests/scripts/test_overlap_c.sh'
[ "$(cat "$PARALLEL_MARK/overlap.max")" = 2 ] || fail "two-worker limit did not overlap exactly two sensors"
check_default 32 8 tests/scripts/test_pass.sh
check_default 1 1 tests/scripts/test_pass.sh
check_default '' 1 tests/scripts/test_pass.sh

rm -f "$PARALLEL_MARK/overlap.active" "$PARALLEL_MARK/overlap.max"
run env HARNESS_SENSOR_CONCURRENCY=2 HARNESS_SENSOR_TEST_TIMEOUT=2 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_overlap_a.sh,tests/scripts/test_overlap_b.sh,tests/scripts/test_overlap_c.sh' --diff HEAD >/dev/null \
  || fail "two-worker overlap fixture failed"
[ "$(cat "$PARALLEL_MARK/overlap.max")" = 2 ] || fail "explicit two-worker limit did not overlap exactly two sensors"

rm -f "$PARALLEL_MARK/overlap.active" "$PARALLEL_MARK/overlap.max" \
  "$PARALLEL_MARK/overlap-a" "$PARALLEL_MARK/overlap-b" "$PARALLEL_MARK/overlap-active" "$PARALLEL_MARK/overlap-observed"
run env HARNESS_SENSOR_CONCURRENCY=1 HARNESS_SENSOR_TEST_TIMEOUT=2 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_overlap_a.sh,tests/scripts/test_overlap_b.sh,tests/scripts/test_overlap_c.sh' --diff HEAD >/dev/null \
  || fail "sequential overlap fixture failed"
[ "$(cat "$PARALLEL_MARK/overlap.max")" = 1 ] || fail "sequential mode overlapped sensors"

cat >"${FIX}/tests/scripts/test_interrupt.sh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$$" >"${PARALLEL_MARK:?}/interrupt.pid"
ps -o pgid= -p "$$" | tr -d ' ' >"${PARALLEL_MARK:?}/interrupt.pgid"
sleep 30 &
printf '%s\n' "$!" >"${PARALLEL_MARK:?}/interrupt.sleep.pid"
touch "${PARALLEL_MARK:?}/interrupt-started"
wait
SH
git -C "$FIX" add tests/scripts/test_interrupt.sh
git -C "$FIX" commit -q -m interrupt-fixture
real_sleep="$(command -v sleep)" || fail "real sleep executable is unavailable"
fake_bin="${TMP}/fake-bin"
mkdir -p "$fake_bin"
cat >"${fake_bin}/sleep" <<'SH'
#!/usr/bin/env bash
duration="${1%%.*}"
if [[ "$duration" =~ ^[0-9]+$ ]] && [ "$duration" -ge 60 ]; then
  printf '%s\n' "$$" >"${PARALLEL_MARK:?}/budget-sleeper.pid"
fi
exec "${REAL_SLEEP_EXECUTABLE:?}" "$@"
SH
chmod +x "${fake_bin}/sleep"
(cd "$FIX" && exec env -u HARNESS_TEST_ACTIVE PATH="${fake_bin}:${PATH}" REAL_SLEEP_EXECUTABLE="$real_sleep" \
  HARNESS_SENSOR_CONCURRENCY=1 HARNESS_SENSOR_TEST_TIMEOUT=30 \
  bash ./scripts/validation/run-sensors.sh green --declared tests/scripts/test_interrupt.sh --diff HEAD >"$PARALLEL_MARK/interrupt.log" 2>&1) &
interrupt_runner=$!
wait_for_interrupt_ready() {
  local deadline=$((SECONDS + 25)) runner_state
  while :; do
    if [ -f "$PARALLEL_MARK/interrupt.pid" ] \
      && [ -f "$PARALLEL_MARK/interrupt.pgid" ] \
      && [ -f "$PARALLEL_MARK/interrupt-started" ] \
      && [ -f "$PARALLEL_MARK/interrupt.sleep.pid" ] \
      && [ -f "$PARALLEL_MARK/budget-sleeper.pid" ]; then
      return 0
    fi
    [ "$SECONDS" -lt "$deadline" ] || return 1
    runner_state="$(ps -o stat= -p "$interrupt_runner" 2>/dev/null || true)"
    [ -n "$runner_state" ] && [[ "$runner_state" != Z* ]] || return 1
    sleep 0.05
  done
}
if ! wait_for_interrupt_ready; then
  [ ! -f "$PARALLEL_MARK/interrupt.log" ] || cat "$PARALLEL_MARK/interrupt.log" >&2
  fail "interruption fixture did not become ready within 25 seconds"
fi
stop_interrupt_runner
interrupt_pid="$(cat "$PARALLEL_MARK/interrupt.pid")"
interrupt_pgid="$(cat "$PARALLEL_MARK/interrupt.pgid")"
[ "$interrupt_pgid" = "$interrupt_pid" ] || fail "interrupted sensor was not in its own process group"
interrupt_sleep_pid="$(cat "$PARALLEL_MARK/interrupt.sleep.pid")"
budget_sleeper_pid="$(cat "$PARALLEL_MARK/budget-sleeper.pid")"
assert_process_reaped "$interrupt_pid" "interrupted sensor"
assert_process_reaped "$interrupt_sleep_pid" "interrupted sensor child"
assert_process_reaped "$budget_sleeper_pid" "interrupted shared-budget timer sleeper"

rm -rf "${FIX}/tests/scripts"
mkdir -p "${FIX}/tests/scripts"
cat >"${FIX}/tests/scripts/test_first.sh" <<'SH'
#!/usr/bin/env bash
touch "${SEQ_MARK:?}/first"
sleep 0.1
exit 0
SH
cat >"${FIX}/tests/scripts/test_second.sh" <<'SH'
#!/usr/bin/env bash
touch "${SEQ_MARK:?}/second"
SH
git -C "$FIX" add -A
git -C "$FIX" commit -q -m sequential-fixture
export SEQ_MARK="${TMP}/sequential"
mkdir -p "$SEQ_MARK"
rm -rf "$FIX/.copilot-tracking/issues/issue-669/sensor-runs"
mkdir -p "$FIX/.copilot-tracking/issues/issue-669/sensor-runs/run.old"
printf 'sensor\telapsed_ms\texit_status\tlog\ntests/scripts/test_second.sh\t2000\t0\told.log\ntests/scripts/test_first.sh\t100\t0\told.log\n' \
  >"$FIX/.copilot-tracking/issues/issue-669/sensor-runs/run.old/sensors.tsv"
out="$(run env HARNESS_SENSOR_CONCURRENCY=1 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_first.sh,tests/scripts/test_second.sh' --diff HEAD 2>&1)" \
  || { printf '%s\n' "$out"; fail "sequential mode regressed"; }
grep -Fxq 'Sensor concurrency: 1' <<<"$out" || fail "sequential override not reported"
grep -q '^SENSORS green .* scope=scoped ran=2 failed=0$' <<<"$out" \
  || fail "sequential summary or count changed"
first_pos="$(grep -bn '^SENSOR tests/scripts/test_second.sh ' <<<"$out" | cut -d: -f1)"
second_pos="$(grep -bn '^SENSOR tests/scripts/test_first.sh ' <<<"$out" | cut -d: -f1)"
[ -n "$first_pos" ] && [ -n "$second_pos" ] && [ "$first_pos" -lt "$second_pos" ] \
  || { printf '%s\n' "$out"; fail "slowest-first ordering did not use the latest sensors.tsv"; }

evidence="$FIX/.copilot-tracking/issues/issue-669/sensor-evidence.jsonl"
[ -f "$evidence" ] || fail "sequential green run did not record evidence"
seq_rows="$(wc -l <"$evidence" | tr -d ' ')"
seq_row="$(tail -n1 "$evidence")"
seq_diag="$(sed -n 's/^DIAGNOSTICS //p' <<<"$out" | head -n1)"
conc_out="$(run env HARNESS_SENSOR_CONCURRENCY=2 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_first.sh,tests/scripts/test_second.sh' --diff HEAD 2>&1)" \
  || fail "parallel mode regressed on the passing fixtures"
grep -q '^SENSORS green .* scope=scoped ran=2 failed=0$' <<<"$conc_out" \
  || fail "parallel summary differs from sequential summary"
[ "$(wc -l <"$evidence" | tr -d ' ')" = "$((seq_rows + 1))" ] \
  || fail "parallel pass did not append one evidence row"
conc_row="$(tail -n1 "$evidence")"
conc_diag="$(sed -n 's/^DIAGNOSTICS //p' <<<"$conc_out" | head -n1)"
for field in head mode scope ran failed schema_version; do
  [ "$(jq -r --arg field "$field" '.[$field]' <<<"$seq_row")" = \
    "$(jq -r --arg field "$field" '.[$field]' <<<"$conc_row")" ] \
    || fail "evidence parity changed field: $field"
done
seq_result="$(tail -n +2 "$seq_diag" | cut -f1,3 | sort)"
conc_result="$(tail -n +2 "$conc_diag" | cut -f1,3 | sort)"
[ "$seq_result" = "$conc_result" ] || fail "diagnostic identities/statuses differ between sequential and parallel runs"
assert_timing_fields() {
  awk -F '\t' '
    NR == 1 { if ($2 != "elapsed_ms") invalid=1; next }
    $2 !~ /^[0-9]+$/ { invalid=1 }
    END { exit invalid || NR < 2 }
  ' "$1"
}
assert_timing_fields "$seq_diag" || fail "sequential diagnostics lost elapsed timing fields"
assert_timing_fields "$conc_diag" || fail "parallel diagnostics lost elapsed timing fields"

printf 'PASS: concurrent scheduling and pass/fail/hang cleanup contract\n'
