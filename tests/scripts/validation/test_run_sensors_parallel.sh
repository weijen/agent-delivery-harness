#!/usr/bin/env bash
# Miniature parallel runner contract for run-sensors.sh.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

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
touch "${PARALLEL_MARK:?}/hang"
sleep 5
exit 0
SH
cat >"${FIX}/tests/scripts/test_after.sh" <<'SH'
#!/usr/bin/env bash
[ -f "${PARALLEL_MARK:?}/pass" ] && [ -f "${PARALLEL_MARK:?}/fail" ] && [ -f "${PARALLEL_MARK:?}/hang" ]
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
  --declared 'tests/scripts/test_pass.sh,tests/scripts/test_fail.sh,tests/scripts/test_hang.sh' --diff HEAD 2>&1)"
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
pass_tmp="$(cat "$PARALLEL_MARK/pass.tmp")"
fail_tmp="$(cat "$PARALLEL_MARK/fail.tmp")"
hang_tmp="$(cat "$PARALLEL_MARK/hang.tmp")"
[ "$pass_tmp" != "$fail_tmp" ] && [ "$pass_tmp" != "$hang_tmp" ] && [ "$fail_tmp" != "$hang_tmp" ] \
  || fail "concurrent sensors did not receive isolated temporary directories"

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
grep -q '^SENSORS green .* scope=scoped ran=2 failed=0$' <<<"$out" \
  || fail "sequential summary or count changed"
first_pos="$(grep -bn '^SENSOR tests/scripts/test_second.sh ' <<<"$out" | cut -d: -f1)"
second_pos="$(grep -bn '^SENSOR tests/scripts/test_first.sh ' <<<"$out" | cut -d: -f1)"
[ -n "$first_pos" ] && [ -n "$second_pos" ] && [ "$first_pos" -lt "$second_pos" ] \
  || { printf '%s\n' "$out"; fail "slowest-first ordering did not use the latest sensors.tsv"; }

evidence="$FIX/.copilot-tracking/issues/issue-669/sensor-evidence.jsonl"
[ -f "$evidence" ] || fail "sequential green run did not record evidence"
seq_rows="$(wc -l <"$evidence" | tr -d ' ')"
conc_out="$(run env HARNESS_SENSOR_CONCURRENCY=2 ./scripts/run-sensors.sh green \
  --declared 'tests/scripts/test_first.sh,tests/scripts/test_second.sh' --diff HEAD 2>&1)" \
  || fail "parallel mode regressed on the passing fixtures"
grep -q '^SENSORS green .* scope=scoped ran=2 failed=0$' <<<"$conc_out" \
  || fail "parallel summary differs from sequential summary"
[ "$(wc -l <"$evidence" | tr -d ' ')" = "$((seq_rows + 1))" ] \
  || fail "parallel pass did not append one evidence row"

printf 'PASS: concurrent scheduling and pass/fail/hang cleanup contract\n'
