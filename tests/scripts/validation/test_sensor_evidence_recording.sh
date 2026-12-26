#!/usr/bin/env bash
# test_sensor_evidence_recording.sh — regression sensor for issue #441 F1:
# run-sensors.sh records each GREEN summary (failed=0) as a script-written
# JSON evidence row so the reviewer never depends on hand-copied bookkeeping.
#
# Contract under test:
#   * a passing green/gate run appends one JSON row to
#     <main-root>/.copilot-tracking/issues/issue-NN/sensor-evidence.jsonl
#     with schema_version, timestamp, mode, head, scope, ran, failed=0,
#     and a checksum field;
#   * head matches the fixture HEAD sha; mode matches the summary label;
#   * a failing run records NO row (evidence means green, failures live in
#     the process exit and trace);
#   * issue resolution follows the trace-lib precedence (branch
#     feature/issue-NN-* here);
#   * recording failure is warn-only: with an unwritable tracking dir the
#     run still exits by sensor result alone.
#
# Exit codes: 0 contract honored · 1 a contract obligation regressed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

command -v jq >/dev/null 2>&1 || fail "jq is required for this sensor"

# --- Hermetic fixture repo on an issue branch ---------------------------------
FIX="${TMP_DIR}/fixture-repo"
mkdir -p "${FIX}/scripts/lib" "${FIX}/scripts/validation" "${FIX}/tests/scripts" "${FIX}/tests/scripts/validation" "${FIX}/tests/meta"
cp "${ROOT}/scripts/run-sensors.sh" "${FIX}/scripts/"
printf '#!/usr/bin/env bash\nbash -n scripts/run-sensors.sh\n' >"$FIX/scripts/validation/check-shell.sh"
chmod +x "$FIX/scripts/validation/check-shell.sh"
cp "${ROOT}/scripts/lib/test-budget-lib.sh" "${FIX}/scripts/lib/"
cp "${ROOT}/scripts/validation/run-sensors.sh" \
  "${ROOT}/scripts/validation/affected-sensors.sh" "${FIX}/scripts/validation/"
[ -f "${ROOT}/scripts/lib/trace-lib.sh" ] && cp "${ROOT}/scripts/lib/trace-lib.sh" "${FIX}/scripts/lib/"
cat > "${FIX}/tests/scripts/test_green.sh" <<'SH'
#!/usr/bin/env bash
exit 0
SH
git -C "$FIX" init -q -b main
git -C "$FIX" config user.name t; git -C "$FIX" config user.email t@example.invalid
git -C "$FIX" add -A; git -C "$FIX" commit -q -m base
git -C "$FIX" update-ref refs/remotes/origin/main HEAD
git -C "$FIX" checkout -q -b feature/issue-77-fixture-work
head_sha="$(git -C "$FIX" rev-parse HEAD)"

EVIDENCE="${FIX}/.copilot-tracking/issues/issue-77/sensor-evidence.jsonl"
run() { (cd "$FIX" && ./scripts/run-sensors.sh "$@" 2>&1); }

# 1. A green declared run records exactly one well-formed evidence row.
run green --declared tests/scripts/test_green.sh --diff HEAD >/dev/null \
  || fail "green run with a passing sensor must exit 0"
[ -f "$EVIDENCE" ] || fail "green run must create ${EVIDENCE#"$FIX"/}"
[ "$(wc -l < "$EVIDENCE" | tr -d ' ')" = "1" ] \
  || fail "exactly one evidence row expected after one green run"
row="$(head -n1 "$EVIDENCE")"
jq -e . >/dev/null 2>&1 <<<"$row" || fail "evidence row is not valid JSON: $row"
[ "$(jq -r '.head' <<<"$row")" = "$head_sha" ] \
  || fail "evidence head must match the run HEAD (got: $(jq -r '.head' <<<"$row"))"
[ "$(jq -r '.mode' <<<"$row")" = "green" ] \
  || fail "evidence mode must match the summary label (got: $(jq -r '.mode' <<<"$row"))"
[ "$(jq -r '.scope' <<<"$row")" = "scoped" ] \
  || fail "evidence scope must be scoped for a declared green run"
[ "$(jq -r '.failed' <<<"$row")" = "0" ] || fail "evidence rows record only failed=0 runs"
[ "$(jq -r '.ran' <<<"$row")" = "1" ] || fail "evidence ran count must match the run"
[ "$(jq -r '.schema_version' <<<"$row")" = "1" ] || fail "evidence row needs schema_version 1"
[ -n "$(jq -r '.timestamp // empty' <<<"$row")" ] || fail "evidence row needs a timestamp"
[ -n "$(jq -r '.checksum // empty' <<<"$row")" ] || fail "evidence row needs a checksum"

# 2. A gate run appends a second row with the gate label and applicable scope.
run --gate pre-pr >/dev/null || fail "all-green gate run must exit 0"
[ "$(wc -l < "$EVIDENCE" | tr -d ' ')" = "2" ] \
  || fail "gate run must append a second evidence row"
row2="$(tail -n1 "$EVIDENCE")"
[ "$(jq -r '.mode' <<<"$row2")" = "pre-pr" ] \
  || fail "gate evidence mode must be the gate name (got: $(jq -r '.mode' <<<"$row2"))"
[ "$(jq -r '.scope' <<<"$row2")" = "applicable" ] || fail "gate evidence scope must be applicable"

# 3. A failing run records no row.
cat > "${FIX}/tests/scripts/test_red.sh" <<'SH'
#!/usr/bin/env bash
exit 1
SH
set +e
run green --declared tests/scripts/test_red.sh --diff HEAD >/dev/null
rc=$?
set -e
[ "$rc" = "1" ] || fail "failing sensor run must exit 1 (got ${rc})"
[ "$(wc -l < "$EVIDENCE" | tr -d ' ')" = "2" ] \
  || fail "failing run must NOT append an evidence row"

# 4. Recording is warn-only: an unwritable tracking dir does not break the run.
rm -f "${FIX}/tests/scripts/test_red.sh"
chmod -w "${FIX}/.copilot-tracking/issues/issue-77"
set +e
out="$(run green --declared tests/scripts/test_green.sh --diff HEAD)"
rc=$?
set -e
chmod +w "${FIX}/.copilot-tracking/issues/issue-77"
[ "$rc" = "0" ] || fail "green run must still exit 0 when evidence recording fails (got ${rc}: $out)"

# Near-exhausted fixture state, never a production budget override.
mkdir "$TMP_DIR/deadline"
printf '899000 0 0\n' >"$TMP_DIR/deadline/state"
printf '#!/usr/bin/env bash\nsleep 30\n' >"$FIX/tests/scripts/test_timeout.sh"
printf '#!/usr/bin/env bash\ntouch later-started\n' >"$FIX/tests/scripts/test_z_later.sh"
rows="$(wc -l <"$EVIDENCE")"
rc=0
# Keep the second sensor queued when the first exhausts the budget.
out="$(cd "$FIX" && env -u HARNESS_TEST_ACTIVE HARNESS_TEST_SESSION="$TMP_DIR/deadline" HARNESS_SENSOR_CONCURRENCY=1 \
  ./scripts/run-sensors.sh green --declared 'tests/scripts/test_timeout.sh,tests/scripts/test_z_later.sh' --diff HEAD 2>&1)" || rc=$?
[ "$rc" = 124 ] || fail "timeout must retain a nonzero timeout exit (got $rc: $out)"
grep -q 'TIMEOUT.*phase=tests/scripts/test_timeout.sh' <<<"$out" || fail "timeout lacks active sensor"
[ ! -f "$FIX/later-started" ] || fail "timeout started remaining sensor"
[ "$(wc -l <"$EVIDENCE")" = "$rows" ] || fail "timeout appended successful gate evidence"

# Lifecycle inputs exported by the caller reach the runner, never a sensor.
rm -f "$FIX/tests/scripts/test_timeout.sh" "$FIX/tests/scripts/test_z_later.sh"
cat > "${FIX}/tests/scripts/test_clean_env.sh" <<'SH'
#!/usr/bin/env bash
leaked="$(compgen -e | grep -E '^((TRACE|RELEASE|REQUIRE|ARM|REVIEW_GATE|SKIP|POST_PR|CREATE_PR)_|(ABANDONED|FORCE|DELETE_BRANCH)$)' || true)"
[ -z "$leaked" ] || { printf 'leaked: %s\n' $leaked; exit 1; }
[ -n "${HARNESS_TEST_SESSION:-}" ] || { printf 'shared budget lost\n'; exit 1; }
[ "${FORCE_COLOR:-}" = 0 ] || { printf 'unrelated variable lost\n'; exit 1; }
SH
git -C "$FIX" add -A; git -C "$FIX" commit -q -m clean-env
problems=""
for mode in green pre-pr; do
  if [ "$mode" = green ]; then
    args=(green --declared tests/scripts/test_clean_env.sh --diff HEAD)
  else
    args=(--gate pre-pr)
  fi
  out="$(export TRACE_ISSUE=88 TRACE_REPAIR_SCOPE=R1 RELEASE_REJECT_CAP=1 REQUIRE_AZ=1 \
    ARM_TENANT_ID=fixture REVIEW_GATE_APPROVE_PHASE=1 SKIP_CI_GATE=1 POST_PR_ROUND_CAP=9 \
    CREATE_PR_NO_REWRITE=1 ABANDONED=1 FORCE=1 DELETE_BRANCH=1 FORCE_COLOR=0
    run "${args[@]}")" || true
  grep -q '^PASS tests/scripts/test_clean_env.sh$' <<<"$out" \
    || problems+="${mode}: ${out}"$'\n'
  [ "$(jq -r --arg mode "$mode" 'select(.mode == $mode) | .failed' \
    "${FIX}/.copilot-tracking/issues/issue-88/sensor-evidence.jsonl" 2>/dev/null)" = 0 ] \
    || problems+="${mode}: no evidence recorded under the caller's TRACE_ISSUE"$'\n'
done
[ -z "$problems" ] || fail "sensor environment is not isolated: ${problems}"

printf 'PASS: run-sensors.sh records script-written green evidence rows\n'
