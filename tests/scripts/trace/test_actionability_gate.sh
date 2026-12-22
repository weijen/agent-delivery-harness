#!/usr/bin/env bash
# Consolidated review-verdict semantics sensor for issues #303, #318, #324,
# and #330. It keeps one fixture and the strongest behavioral judgments across
# actionability, finding identity, attribution, repair scope, completeness, and
# economics.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
CHECKER="${ROOT}/scripts/trace/check-trace-consistency.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/fixture.sh"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

command -v jq >/dev/null 2>&1 || fail "jq is required"

OUT="${TMP_DIR}/checker.out"

verdict() {
  local line="$1" fid="$2" outcome="$3" extra="${4:-}"
  [ -n "$extra" ] || extra='{}'
  jq -nc \
    --arg ts "2026-07-20T10:$(printf '%02d' "$line"):00Z" \
    --arg fid "$fid" \
    --arg outcome "$outcome" \
    --argjson extra "$extra" '
      {
        schema_version: 1,
        timestamp: $ts,
        span: "agent",
        "harness.issue": 318,
        "harness.version": "0.0.0-dev",
        "gen_ai.operation.name": "invoke_agent",
        "gen_ai.agent.name": "code-review-subagent",
        "harness.lifecycle_step": "review_verdict",
        "harness.feature_id": $fid,
        "harness.outcome": $outcome
      } + $extra'
}

prepare_case() {
  local name="$1"
  CASE_DIR="${TMP_DIR}/${name}"
  TRACE="${CASE_DIR}/trace.jsonl"
  mkdir -p "$CASE_DIR"
  printf '# Issue 318 progress\n\nStatus: in progress.\n\n## Action Log\n\n' \
    > "${CASE_DIR}/progress.md"
  printf '{"features":[]}\n' > "${CASE_DIR}/feature_list.json"
  : > "$TRACE"
}

run_checker() {
  local rc=0
  "$CHECKER" "$TRACE" >"$OUT" 2>&1 || rc=$?
  CHECK_RC="$rc"
}

assert_has() {
  grep -Fq "$1" "$OUT" || {
    cat "$OUT" >&2
    fail "expected checker output to contain: $1"
  }
}

assert_lacks() {
  if grep -Fq "$1" "$OUT"; then
    cat "$OUT" >&2
    fail "expected checker output not to contain: $1"
  fi
}

valid_fail_extra() {
  local suffix="$1"
  jq -nc --arg suffix "$suffix" '{
    "harness.failure_class": "spec-violation",
    "harness.finding_fingerprint": ("sha256:" + $suffix),
    "harness.finding_baseline_state": "new",
    "harness.actionable": "true",
    "harness.finding_reproduction": "run the focused sensor"
  }'
}

reviewed_fail_extra() {
  local suffix="$1" sha="$2" repeat_of="${3:-}"
  valid_fail_extra "$suffix" | jq -c \
    --arg sha "$sha" \
    --arg repeat_of "$repeat_of" '
      . + {"harness.reviewed_sha": $sha}
      + if $repeat_of == "" then {} else {"harness.repeat_of": $repeat_of} end'
}

# 1. Actionability controls reject counting and rejects malformed persisted
# values without letting non-actionable findings trip the cap. Missing
# reviewed_sha preserves the historical raw three-failure behavior.
prepare_case actionability
{
  verdict 1 foo fail "$(valid_fail_extra foo-1)"
  verdict 2 foo fail "$(valid_fail_extra foo-2)"
  verdict 3 foo fail "$(valid_fail_extra foo-3)"
  verdict 4 bar fail "$(valid_fail_extra bar-1)"
  verdict 5 bar fail "$(valid_fail_extra bar-2)"
  verdict 6 bar fail '{
    "harness.failure_class":"spec-violation",
    "harness.finding_fingerprint":"sha256:bar-3",
    "harness.finding_baseline_state":"new",
    "harness.actionable":"false"
  }'
  verdict 7 baz fail '{
    "harness.failure_class":"spec-violation",
    "harness.finding_fingerprint":"sha256:baz",
    "harness.finding_baseline_state":"new",
    "harness.actionable":"true"
  }'
  verdict 8 qux fail '{
    "harness.failure_class":"spec-violation",
    "harness.finding_fingerprint":"sha256:qux",
    "harness.finding_baseline_state":"new",
    "harness.actionable":"yes"
  }'
} > "$TRACE"
run_checker
assert_has 'review_reject_cap_exceeded foo'
assert_lacks 'review_reject_cap_exceeded bar'
assert_has 'actionable_without_evidence line 7'
assert_has 'actionable_invalid line 8'
assert_has 'non_actionable_finding line 6 bar'

# Same-SHA resubmission is one unrepaired defect and trips at three.
prepare_case same-sha-repeat
{
  verdict 1 same-sha fail "$(reviewed_fail_extra same-sha-1 sha-a)"
  verdict 2 same-sha fail "$(reviewed_fail_extra same-sha-2 sha-a)"
  verdict 3 same-sha fail "$(reviewed_fail_extra same-sha-3 sha-a)"
} > "$TRACE"
run_checker
assert_has 'review_reject_cap_exceeded same-sha'

# A round is one review event at one reviewed SHA: however many findings one
# round reports, neither the same-SHA rule, the repeat_of chain rule nor the
# five-failure backstop may trip.
in_event() { jq -c --arg event "$1" '. + {"harness.review_event_id": $event}'; }
prepare_case one-round
{
  for n in 1 2 3; do
    verdict "$n" three fail "$(reviewed_fail_extra "three-$n" sha-a | in_event round-1)"
  done
  for n in 4 5 6 7 8; do
    verdict "$n" five fail "$(reviewed_fail_extra "five-$n" sha-a | in_event round-1)"
  done
  verdict 9 linked fail "$(reviewed_fail_extra linked-1 sha-a | in_event round-1)"
  verdict 10 linked fail "$(reviewed_fail_extra linked-2 sha-a sha256:linked-1 | in_event round-1)"
  verdict 11 linked fail "$(reviewed_fail_extra linked-3 sha-a sha256:linked-2 | in_event round-1)"
} > "$TRACE"
run_checker
assert_lacks 'review_reject_cap_exceeded three'
assert_lacks 'review_reject_cap_exceeded five'
assert_lacks 'review_reject_cap_exceeded linked'

# Separate rounds still trip each rule. An event ID reused at another SHA is
# another round, and a missing SHA keeps the raw three-failure cap.
prepare_case separate-rounds
{
  for n in 1 2 3; do
    verdict "$n" same fail "$(reviewed_fail_extra "same-$n" sha-a | in_event "round-$n")"
  done
  for n in 4 5 6 7; do
    verdict "$n" spread fail "$(reviewed_fail_extra "spread-$n" sha-a | in_event round-1)"
  done
  verdict 8 spread fail "$(reviewed_fail_extra spread-8 sha-a | in_event round-2)"
  for n in 9 10 11 12; do
    verdict "$n" reused fail "$(reviewed_fail_extra "reused-$n" sha-a | in_event round-1)"
  done
  verdict 13 reused fail "$(reviewed_fail_extra reused-13 sha-b | in_event round-1)"
  verdict 14 chain fail "$(reviewed_fail_extra chain-1 sha-a | in_event round-1)"
  verdict 15 chain fail "$(reviewed_fail_extra chain-2 sha-b sha256:chain-1 | in_event round-2)"
  verdict 16 chain fail "$(reviewed_fail_extra chain-3 sha-c sha256:chain-2 | in_event round-3)"
  for n in 17 18 19; do
    verdict "$n" no-sha fail "$(valid_fail_extra "no-sha-$n" | in_event round-1)"
  done
} > "$TRACE"
run_checker
for fid in same spread reused chain no-sha; do
  assert_has "review_reject_cap_exceeded ${fid}"
done

# Tabs and line breaks in finding text must not hide the SHA or event ID that
# tell rounds apart. A blank event ID is an absent one.
multiline() {
  jq -c '. + {
    "harness.finding_reproduction": "run the sensor\n\tobserve\r\nfailure",
    "harness.finding_proposed_fix": "edit\tthe parser\nrerun"
  }'
}
prepare_case multiline-text
{
  for n in 1 2 3; do
    verdict "$n" ml-same fail "$(reviewed_fail_extra "ml-same-$n" sha-a | in_event "round-$n" | multiline)"
  done
  for n in 4 5 6 7 8; do
    verdict "$n" ml-spread fail "$(reviewed_fail_extra "ml-spread-$n" "sha-$n" | in_event "round-$n" | multiline)"
  done
  for n in 9 10 11; do
    verdict "$n" ml-no-event fail "$(reviewed_fail_extra "ml-no-event-$n" sha-a | multiline)"
  done
  for n in 12 13 14; do
    verdict "$n" blank-event fail "$(reviewed_fail_extra "blank-event-$n" sha-a | in_event ' ')"
  done
  for n in 15 16 17; do
    verdict "$n" ml-one-round fail "$(reviewed_fail_extra "ml-one-round-$n" sha-a | in_event round-1 | multiline)"
  done
} > "$TRACE"
run_checker
for fid in ml-same ml-spread ml-no-event blank-event; do
  assert_has "review_reject_cap_exceeded ${fid}"
done
assert_lacks 'review_reject_cap_exceeded ml-one-round'

# Explicit repeat_of chains identify one unrepaired defect across new SHAs.
prepare_case explicit-repeat
{
  verdict 1 explicit fail "$(reviewed_fail_extra repeat-root sha-a)"
  verdict 2 explicit fail "$(reviewed_fail_extra repeat-child sha-b sha256:repeat-root)"
  verdict 3 explicit fail "$(reviewed_fail_extra repeat-grandchild sha-c sha256:repeat-child)"
} > "$TRACE"
run_checker
assert_has 'review_reject_cap_exceeded explicit'

# Three distinct repaired findings at new SHAs warn but do not hard-stop.
prepare_case distinct-repaired
{
  verdict 1 distinct fail "$(reviewed_fail_extra distinct-1 sha-a)"
  verdict 2 distinct fail "$(reviewed_fail_extra distinct-2 sha-b)"
  verdict 3 distinct fail "$(reviewed_fail_extra distinct-3 sha-c)"
} > "$TRACE"
run_checker
assert_lacks 'review_reject_cap_exceeded distinct'
assert_has 'review_reject_count_warning distinct 3'

# A reused component fingerprint still denotes new holes unless repeat_of says
# the prior hole itself remains unrepaired.
prepare_case same-component-new-holes
{
  verdict 1 component fail "$(reviewed_fail_extra component sha-a)"
  verdict 2 component fail "$(reviewed_fail_extra component sha-b)"
  verdict 3 component fail "$(reviewed_fail_extra component sha-c)"
} > "$TRACE"
run_checker
assert_lacks 'review_reject_cap_exceeded component'
assert_has 'review_reject_count_warning component 3'

# Five distinct actionable failures are the moving-goalposts backstop.
prepare_case five-total
{
  verdict 1 moving fail "$(reviewed_fail_extra moving-1 sha-a)"
  verdict 2 moving fail "$(reviewed_fail_extra moving-2 sha-b)"
  verdict 3 moving fail "$(reviewed_fail_extra moving-3 sha-c)"
  verdict 4 moving fail "$(reviewed_fail_extra moving-4 sha-d)"
  verdict 5 moving fail "$(reviewed_fail_extra moving-5 sha-e)"
} > "$TRACE"
run_checker
assert_has 'review_reject_cap_exceeded moving'

# 2. Finding baseline state never substitutes for a stable fingerprint, while
# a complete neighboring finding remains clean.
prepare_case identity
{
  verdict 1 identity-a fail '{
    "harness.failure_class":"spec-violation",
    "harness.finding_baseline_state":"new",
    "harness.actionable":"true",
    "harness.finding_reproduction":"reproduce"
  }'
  verdict 2 identity-b fail "$(valid_fail_extra identity-b)"
} > "$TRACE"
run_checker
assert_has 'finding_fingerprint_missing line 1'
assert_has 'finding_baseline_missing_fingerprint line 1'
assert_lacks 'finding_fingerprint_missing line 2'

# 3. Repair verdict scope is canonical and uses exact token membership.
prepare_case repair-scope
{
  verdict 1 feat-a fail "$(valid_fail_extra repair-a |
    jq -c '. + {"harness.review_mode":"repair","harness.repair_scope":"feat-a,feat-b"}')"
  verdict 2 feat-ab fail "$(valid_fail_extra repair-ab |
    jq -c '. + {"harness.review_mode":"repair","harness.repair_scope":"feat-a,feat-b"}')"
  verdict 3 feat-a fail "$(valid_fail_extra repair-invalid |
    jq -c '. + {"harness.review_mode":"repair","harness.repair_scope":"feat-a, feat-b"}')"
} > "$TRACE"
run_checker
assert_has 'repair_scope_mismatch line 2'
assert_has 'repair_scope_invalid line 3'
assert_lacks 'repair_scope_mismatch line 1'

# A repair verdict with no repair_scope at all must be flagged (reviewer-added
# coverage, issue #375): the most basic repair-scope guard.
prepare_case repair-scope-missing
verdict 1 feat-a fail "$(valid_fail_extra repair-missing |
  jq -c '. + {"harness.review_mode":"repair"}')" > "$TRACE"
run_checker
assert_has 'repair_scope_missing line 1'

# 4. Failed verdicts require attributable features and a closed failure class;
# unmapped findings retain a fingerprint so they can be repaired deterministically.
prepare_case attribution
{
  verdict 1 - fail "$(valid_fail_extra unattributed)"
  verdict 2 unmapped fail '{
    "harness.failure_class":"spec-violation",
    "harness.finding_baseline_state":"new",
    "harness.actionable":"true",
    "harness.finding_reproduction":"reproduce"
  }'
  verdict 3 feat-a fail "$(valid_fail_extra invalid-class |
    jq -c '.["harness.failure_class"]="research"')"
  verdict 4 feat-b fail "$(valid_fail_extra other-no-detail |
    jq -c '.["harness.failure_class"]="other"')"
} > "$TRACE"
run_checker
assert_has 'review_fail_unattributed line 1'
assert_has 'unmapped_without_fingerprint line 2'
assert_has 'failure_class_invalid line 3'
assert_has 'failure_class_other_no_detail line 4'

# 5. Verdict completeness activates only after the review phase starts.
prepare_case verdict-completeness
printf '{"features":[{"id":"feat-missing","passes":true}]}\n' \
  > "${CASE_DIR}/feature_list.json"
printf '%s\n' '{"schema_version":1,"timestamp":"2026-07-20T10:00:00Z","span":"lifecycle","harness.issue":318,"harness.version":"0.0.0-dev","gen_ai.operation.name":"invoke_agent","harness.lifecycle_step":"start","harness.outcome":"pass"}' \
  > "$TRACE"
run_checker
assert_lacks 'review_verdict_missing'
CHECK_RC=0
REVIEW_GATE_APPROVE_PHASE=1 "$CHECKER" "$TRACE" >"$OUT" 2>&1 || CHECK_RC=$?
[ "$CHECK_RC" -ne 0 ] || fail "active review phase must reject a missing verdict"
assert_has 'review_verdict_missing feat-missing'

# 6. The writer validates atomically, then emits all current finding fields in
# one review span.
fixture_repo --with-scripts log-handback.sh,lib/trace-lib.sh,lib/issue-lib.sh
EMIT_REPO="$FIXTURE_REPO"
git -C "$EMIT_REPO" checkout -q -b feature/issue-318-test
mkdir -p "${EMIT_REPO}/.copilot-tracking/issues/issue-318"
printf '# Issue 318 progress\n\n## Action Log\n\n' \
  > "${EMIT_REPO}/.copilot-tracking/issues/issue-318/progress.md"
EMIT_TRACE="${EMIT_REPO}/.copilot-tracking/issues/issue-318/trace.jsonl"
: > "$EMIT_TRACE"
emit_rc=0
(
  cd "$EMIT_REPO"
  TRACE_FAILURE_CLASS=spec-violation \
    TRACE_FINDING_FINGERPRINT=sha256:atomic \
    TRACE_FINDING_BASELINE_STATE=new \
    TRACE_REVIEW_MODE=full \
    scripts/log-handback.sh conductor review_verdict feat-a fail invalid
) >/dev/null 2>&1 || emit_rc=$?
[ "$emit_rc" -ne 0 ] || fail "missing TRACE_ACTIONABLE must hard-fail"
[ ! -s "$EMIT_TRACE" ] || fail "invalid verdict must not write a partial span"
(
  cd "$EMIT_REPO"
  TRACE_ACTIONABLE=true \
    TRACE_FINDING_REPRODUCTION="run test" \
    TRACE_FINDING_PROPOSED_FIX="fix parser" \
    TRACE_FAILURE_CLASS=spec-violation \
    TRACE_FINDING_FINGERPRINT=sha256:atomic \
    TRACE_FINDING_BASELINE_STATE=new \
    TRACE_REVIEW_MODE=repair \
    TRACE_REPAIR_SCOPE=feat-a \
    TRACE_REVIEW_EVENT_ID=event-1 \
    scripts/log-handback.sh conductor review_verdict feat-a fail valid
) >/dev/null
jq -e '
  .["harness.actionable"] == "true"
  and .["harness.finding_reproduction"] == "run test"
  and .["harness.finding_proposed_fix"] == "fix parser"
  and .["harness.finding_fingerprint"] == "sha256:atomic"
  and .["harness.finding_baseline_state"] == "new"
  and .["harness.review_mode"] == "repair"
  and .["harness.repair_scope"] == "feat-a"
  and .["harness.review_event_id"] == "event-1"
' "$EMIT_TRACE" >/dev/null || fail "writer did not emit the complete verdict payload"

# 7. Economics groups by review-event identity and ignores non-actionable fail
# children when deciding a round's outcome.
ECON_TRACE="${TMP_DIR}/economics.jsonl"
{
  verdict 1 feat-a pass '{
    "harness.review_event_id":"event-pass",
    "harness.reviewed_sha":"sha-a",
    "harness.review_mode":"full"
  }'
  verdict 2 feat-b fail '{
    "harness.review_event_id":"event-pass",
    "harness.reviewed_sha":"sha-a",
    "harness.review_mode":"full",
    "harness.actionable":"false"
  }'
  verdict 3 feat-a fail '{
    "harness.review_event_id":"event-fail",
    "harness.reviewed_sha":"sha-a",
    "harness.review_mode":"full",
    "harness.actionable":"true"
  }'
} > "$ECON_TRACE"
ECONOMICS="$(
  # ROOT is resolved dynamically by the fixture.
  # shellcheck source=scripts/lib/economics-report-lib.sh
  # shellcheck disable=SC1091
  source "${ROOT}/scripts/lib/economics-report-lib.sh"
  economics_review_event_summary "$ECON_TRACE"
)"
printf '%s\n' "$ECONOMICS" | jq -e '
  .total == 3 and .covered == 3 and .complete == true
  and .rounds == 2 and .passed == 1 and .failed == 1
' >/dev/null || fail "review-event economics lost identity or actionability semantics"

printf 'consolidated review-verdict semantics contract honored\n'
