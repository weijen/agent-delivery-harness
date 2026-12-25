#!/usr/bin/env bash
# test_trace_lifecycle_e2e.sh — table-driven lifecycle emission and ordered
# trajectory sensor (issues #94 and #375).
#
# Drives one full scripted issue lifecycle against a temp main repo with a
# bare local origin and a fake gh, then asserts the SINGLE main-root
# trace.jsonl tells the whole story in append order:
#
#   1. The lifecycle-span subsequence, in FILE (append) order, is exactly
#        preflight → worktree_create → review_gate_approve → pr_create →
#        pr_merge → finish
#      (D8: order by file position, never timestamps — second-granularity
#      timestamps tie).
#   2. A script × expected-span table verifies each lifecycle entrypoint's
#      retained span and strongest script-specific attributes.
#   3. Every lifecycle span carries harness.outcome=pass, NUMERIC
#      harness.exit_status=0 and NUMERIC harness.duration_ms >= 0.
#   4. A check-feature-list TOOL span appears between the worktree_create
#      and review_gate_approve lifecycle spans (the explicit validation step
#      of the drive; finish-issue's child check appears later).
#   5. Every line passes the #92 contract-driven jq filter.
#   6. One file: no trace ever exists under the worktree path, proving the
#      semantic spine is script-emitted and main-rooted without hook help; the
#      the finish span survives worktree teardown.
#
# This trace is the first real trajectory fixture for
# docs/archive/evaluation/trajectory-evals.md.
#
# Fixture: test_lifecycle_order.sh precedents — pinned PATH (real
# coreutils/git/jq + fake gh), bare local origin, stub init.sh exiting 0.
#
# Exit codes: 0 trajectory contract honored · 1 a contract obligation regressed.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONTRACT="${ROOT}/schemas/trace-schema.v1.json"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

command -v jq >/dev/null 2>&1 \
  || fail "jq is required to validate the lifecycle trace trajectory"

[ -f "$CONTRACT" ] \
  || fail "trace schema contract not found at schemas/trace-schema.v1.json (${CONTRACT})"

# --- Contract-driven span validation ------------------------------------------
# ============================================================================
# TRACE SPAN VALIDATION FILTER (self-contained; issue #97 lifts this unchanged)
# Usage: jq -e --slurpfile contract schemas/trace-schema.v1.json \
#            -f validate-span.jq  <<< "$one_span_json_line"
# A span line is valid iff the filter outputs true (jq -e exit 0). A non-JSON
# line fails jq parsing itself (non-zero exit), which is also a rejection.
# ============================================================================
FILTER="${TMP_DIR}/validate-span.jq"
cat > "$FILTER" <<'JQ'
$contract[0] as $c
| . as $span
| (($span | type) == "object")
  and ((($c.required_common // []) - ($span | keys)) | length == 0)
  and (($c.span_types // []) | index($span.span) != null)
  and (((($c.required_by_span // {})[$span.span // ""] // []) - ($span | keys)) | length == 0)
  and (if $span.span == "lifecycle"
       then (($c.lifecycle_steps // []) | index($span["harness.lifecycle_step"]) != null)
       else true
       end)
JQ

validate_span() {
  printf '%s\n' "$1" \
    | jq -e --slurpfile contract "$CONTRACT" -f "$FILTER" >/dev/null 2>&1
}

link_tools() {
  local dir="$1"; shift
  mkdir -p "$dir"
  local t p
  for t in "$@"; do
    p="$(command -v "$t" || true)"
    [ -n "$p" ] && ln -sf "$p" "${dir}/${t}"
  done
}

# Fake gh spanning the whole lifecycle: pr view resolves 123 only after
# pr create ran (GH_STATE); checks are one green line; merge succeeds;
# pr list returns the merged PR record so finish_progress_finalize can
# confirm the merge evidence.
write_fake_gh() {
  export MERGE_FIXTURE="${ROOT}/tests/scripts/lib/merge-evidence-fixture.sh"
  cat > "$1" <<'SH'
#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$MERGE_FIXTURE"
merge_fixture_response "$@" && exit 0
case "$1 ${2:-}" in
  "issue view")
    case "$*" in
      *"--json parent"*) printf '\n' ;;
      *) printf 'Lifecycle trace fixture\n' ;;
    esac
    exit 0
    ;;
  "pr view")
    if [ -f "${GH_STATE:?}" ]; then
      case "$*" in
        *"state,mergeCommit"*) printf 'MERGED\tdeadbeef0001cafe\n' ;;
        *) echo 123 ;;
      esac
      exit 0
    fi
    exit 1
    ;;
  "pr create")
    printf '%s\n' "$*" >> "${GH_LOG:?}"
    : > "${GH_STATE:?}"
    exit 0
    ;;
  "pr checks")
    printf 'harness-smoke  pass  1m\n'
    exit 0
    ;;
  "pr merge") exit 0 ;;
  "pr list")
    if [ -f "${GH_STATE:?}" ]; then
      printf '[{"headRefName":"feature/issue-42-e2e","state":"MERGED","mergedAt":"2024-01-01T00:00:00Z","number":123}]\n'
    else
      printf '[]\n'
    fi
    exit 0
    ;;
esac
exit 1
SH
  chmod +x "$1"
}

BIN="${TMP_DIR}/bin"
link_tools "$BIN" bash sh env git basename dirname mkdir rmdir rm cat sed tr cut \
  grep printf jq date od wc awk sort comm uniq mktemp mkfifo head tail ls cp mv ln touch \
  uname true false find shasum sha256sum perl
write_fake_gh "${BIN}/gh"
export GH_STATE="${TMP_DIR}/gh.state"
export GH_LOG="${TMP_DIR}/gh.log"
: > "$GH_LOG"

unset TRACE_ISSUE TRACE_PARENT_SPAN_ID REQUIRE_FEATURES_COMPLETE SKIP_INIT FORCE DELETE_BRANCH 2>/dev/null || true
# Hermeticity (issue #329): finish-issue.sh closeout now joins native Copilot
# economics from ${COPILOT_CLI_STATE_ROOT}/<session>/events.jsonl. Pin the root
# to an isolated empty dir and unset the ambient session id so this fixture's
# assertions never read the real developer ~/.copilot session state.
unset COPILOT_AGENT_SESSION_ID 2>/dev/null || true
export COPILOT_CLI_STATE_ROOT="${TMP_DIR}/native-empty"

# --- Fixture: main repo with all harness scripts + bare origin ------------------
R="${TMP_DIR}/repo"
mkdir -p "${R}/scripts/lib" "${R}/scripts/validation" "${R}/schemas" "${R}/docs" "${R}/tests/scripts" "${R}/tests/scripts/validation"
printf '#!/usr/bin/env bash\nbash -n scripts/validation/review-gate.sh\n' >"${R}/tests/scripts/test_review_syntax.sh"
printf '#!/usr/bin/env bash\nbash -n scripts/run-sensors.sh\n' >"$R/scripts/validation/check-shell.sh"
chmod +x "$R/scripts/validation/check-shell.sh"
for s in lib/test-budget-lib.sh lib/issue-lib.sh lib/lifecycle-runtime-lib.sh start-issue.sh lifecycle/start-issue.sh validation/check-feature-list.sh validation/review-gate.sh \
         create-pr.sh lifecycle/create-pr.sh run-sensors.sh validation/run-sensors.sh validation/affected-sensors.sh merge-pr.sh lifecycle/merge-pr.sh finish-issue.sh lifecycle/finish-issue.sh \
         lib/finish-lib.sh lib/economics-report-lib.sh lib/trace-lib.sh \
         lib/ci-coverage-lib.sh \
         validation/rebind-evidence.sh validation/verify-sensor-evidence.sh; do
  mkdir -p "${R}/scripts/$(dirname "$s")"
  cp "${ROOT}/scripts/${s}" "${R}/scripts/${s}"
done
cp "${ROOT}/schemas/trace-schema.v1.json" "${R}/schemas/trace-schema.v1.json"
cat > "${R}/scripts/init.sh" <<'SH'
#!/usr/bin/env bash
echo "stub preflight ok"
exit 0
SH
chmod +x "${R}/scripts/init.sh"
git -C "$R" init -q -b main
git -C "$R" config user.name "Harness Test"
git -C "$R" config user.email "harness-test@example.invalid"
printf '/.worktrees/\n.copilot-tracking/\n' > "${R}/.gitignore"
printf 'fixture\n' > "${R}/README.md"
printf '# Progress\n\nbaseline\n' > "${R}/docs/PROGRESS.md"
mkdir -p "$R/profiles"
cp "$ROOT/profiles/"{python,node}.profile.sh "$R/profiles/"
git -C "$R" add .gitignore README.md docs/PROGRESS.md scripts schemas tests profiles
git -C "$R" commit -q -m initial
git clone -q --bare "$R" "${TMP_DIR}/origin.git"
git -C "$R" remote add origin "${TMP_DIR}/origin.git"
git -C "$R" fetch -q origin main

WT="${R}/.worktrees/issue-42"
TRACE="${R}/.copilot-tracking/issues/issue-42/trace.jsonl"
WT_TRACE="${WT}/.copilot-tracking/issues/issue-42/trace.jsonl"

run_step() { # run_step <label> <cwd> <cmd...>
  local label="$1" cwd="$2"; shift 2
  (cd "$cwd" && PATH="$BIN" "$@") > "${TMP_DIR}/${label}.out" 2>&1 \
    || { cat "${TMP_DIR}/${label}.out"; fail "lifecycle step '${label}' failed — trajectory cannot be recorded"; }
}

# --- Drive the full scripted lifecycle ------------------------------------------
run_step start "$R" ./scripts/start-issue.sh 42 SLUG=e2e
[ -d "$WT" ] || fail "start-issue did not create the issue-42 worktree"

# Conductor authors a COMPLETE feature list (passes:true + verification).
printf '%s\n' '{"features":[{"id":"a","title":"A","steps":[],"passes":true,"verification":"done"}]}' \
  > "${WT}/.copilot-tracking/issues/issue-42/feature_list.json"

# Keep docs/PROGRESS.md distinct as inert historical fixture data.
printf '# Progress\n\nissue-42 shipped\n' > "${WT}/docs/PROGRESS.md"
git -C "$WT" add docs/PROGRESS.md
git -C "$WT" commit -q -m "issue-42: progress update"

run_step check "$WT" ./scripts/validation/check-feature-list.sh 42 SLUG=e2e
run_step prepare "$WT" ./scripts/create-pr.sh --prepare

# The end-of-issue review records a passing per-feature verdict at HEAD before
# approve — required since #447 (verdict currency): approve refuses when the
# newest passing verdict does not cover HEAD's product content.
printf '{"schema_version":1,"timestamp":"2026-08-08T00:00:00Z","span":"agent","harness.issue":42,"harness.version":"0.0.0-e2e","span_id":"e2e0000000000001","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"a","harness.outcome":"pass","harness.review_mode":"full","harness.reviewed_sha":"%s"}\n' \
  "$(git -C "$WT" rev-parse HEAD)" >> "$TRACE"

run_step approve "$WT" ./scripts/validation/review-gate.sh approve
run_step pre-pr "$WT" ./scripts/run-sensors.sh --gate pre-pr
run_step create-pr "$WT" ./scripts/create-pr.sh --title "t" --body "b"
run_step merge-pr "$WT" ./scripts/merge-pr.sh

# D1: even before teardown, NO trace file may exist under the worktree.
[ ! -e "$WT_TRACE" ] \
  || fail "a trace file appeared under the worktree (${WT_TRACE}) — plan D1 requires ONE main-root file"

run_step finish "$R" env FORCE=1 ./scripts/finish-issue.sh 42 SLUG=e2e
[ ! -e "$WT" ] || fail "finish-issue did not remove the worktree"

# --- Assert the trajectory --------------------------------------------------------
[ -f "$TRACE" ] || fail "main-root trace file missing after a full lifecycle run (${TRACE})"

# 1+4. Every line passes the contract filter (and the finish span survived
# teardown because the file lives at the MAIN root).
n=0
while IFS= read -r line; do
  n=$((n + 1))
  validate_span "$line" \
    || fail "trace line ${n} rejected by the contract-driven jq validation filter: ${line}"
done < "$TRACE"
[ "$n" -gt 0 ] || fail "trace file is empty"

# 2. Each lifecycle entrypoint emits its expected span exactly once. The
# assertion key selects the strongest entrypoint-specific payload obligation.
while IFS='|' read -r script step assertion_key; do
  [ -n "$script" ] || continue
  count="$(jq -r --arg step "$step" '
    [select(.span == "lifecycle" and .["harness.lifecycle_step"] == $step)]
    | length
  ' "$TRACE" | awk '{sum += $1} END {print sum + 0}')"
  [ "$count" = "1" ] \
    || fail "${script}: expected exactly one ${step} lifecycle span, got ${count}"

  case "$assertion_key" in
    issue)
      filter='.["harness.issue"] == 42'
      ;;
    branch)
      filter='.["harness.branch"] == "feature/issue-42-e2e"'
      ;;
    pr)
      filter='(.["harness.pr_number"] | tostring) == "123"'
      ;;
    merge)
      filter='
        (.["harness.pr_number"] | tostring) == "123"
        and .["harness.merge_state"] == "MERGED"
        and .["harness.merge_sha"] == "deadbeef0001cafe"'
      ;;
    finish)
      filter='
        .["harness.worktree_removed"] == "true"
        and ([keys[] | select(startswith("harness.economics."))] | length == 0)'
      ;;
    *)
      fail "unknown lifecycle matrix assertion key: ${assertion_key}"
      ;;
  esac
  jq -e --arg step "$step" "
    select(.span == \"lifecycle\" and .[\"harness.lifecycle_step\"] == \$step)
    | ${filter}
  " "$TRACE" >/dev/null \
    || fail "${script}: ${step} span failed ${assertion_key} payload assertion"
done <<'MATRIX'
start-issue.sh|preflight|issue
start-issue.sh|worktree_create|branch
review-gate.sh|review_gate_approve|issue
create-pr.sh|pr_create|pr
merge-pr.sh|pr_merge|merge
finish-issue.sh|finish|finish
MATRIX

# Collapsed create/finish internals must not reappear as child tool spans. The
# explicit preparation/feature-list checks, retained log-completeness gate, and
# post-teardown report-time economics span are allowed.
unexpected_tools="$(jq -r '
  select(
    .span == "tool"
    and .["gen_ai.tool.name"] != "check-feature-list"
    and .["gen_ai.tool.name"] != "create-pr.prepare"
    and .["gen_ai.tool.name"] != "review-gate.log-completeness"
    and .["gen_ai.tool.name"] != "finish-issue.economics")
  | .["gen_ai.tool.name"]
' "$TRACE")"
[ -z "$unexpected_tools" ] \
  || fail "collapsed lifecycle children reappeared as tool spans: ${unexpected_tools}"
jq -se '
  [.[] | select(.span == "tool" and .["gen_ai.tool.name"] == "create-pr.prepare")]
  | length == 1
' "$TRACE" >/dev/null || fail "explicit preparation must emit exactly one tool span"

# 3. Lifecycle subsequence in FILE ORDER is exactly the contract order (D8).
steps="$(jq -r 'select(.span == "lifecycle") | .["harness.lifecycle_step"]' "$TRACE" | paste -sd, -)"
[ "$steps" = "preflight,worktree_create,review_gate_approve,pr_create,pr_merge,finish" ] \
  || fail "lifecycle spans out of order or incomplete: expected 'preflight,worktree_create,review_gate_approve,pr_create,pr_merge,finish' in append order, got '${steps}'"

# 4. Every lifecycle span: outcome=pass, numeric exit_status=0, numeric duration.
jq -e '
    select(.span == "lifecycle")
    | (.["harness.outcome"] == "pass")
      and (.["harness.exit_status"] == 0)
      and ((.["harness.exit_status"] | type) == "number")
      and ((.["harness.duration_ms"] | type) == "number")
      and (.["harness.duration_ms"] >= 0)
      and (.["harness.issue"] == 42)
  ' "$TRACE" >/dev/null \
  || fail "every lifecycle span must carry harness.outcome=pass, numeric harness.exit_status=0, numeric harness.duration_ms >= 0, harness.issue=42"

# 5. The explicit check-feature-list TOOL span sits between worktree_create
#    and review_gate_approve (file positions).
idx_wt="$(jq -n 'first(inputs | select(.value.span == "lifecycle" and .value["harness.lifecycle_step"] == "worktree_create") | .key)' \
  < <(jq -c '.' "$TRACE" | jq -c -n '[inputs] | to_entries[]'))"
idx_check="$(jq -n 'first(inputs | select(.value.span == "tool" and .value["gen_ai.tool.name"] == "check-feature-list") | .key)' \
  < <(jq -c '.' "$TRACE" | jq -c -n '[inputs] | to_entries[]'))"
idx_approve="$(jq -n 'first(inputs | select(.value.span == "lifecycle" and .value["harness.lifecycle_step"] == "review_gate_approve") | .key)' \
  < <(jq -c '.' "$TRACE" | jq -c -n '[inputs] | to_entries[]'))"
if [ -z "$idx_wt" ] || [ "$idx_wt" = "null" ]; then
  fail "worktree_create span not found for position check"
fi
if [ -z "$idx_check" ] || [ "$idx_check" = "null" ]; then
  fail "no check-feature-list tool span found in the trajectory"
fi
if [ -z "$idx_approve" ] || [ "$idx_approve" = "null" ]; then
  fail "review_gate_approve span not found for position check"
fi
if [ "$idx_check" -le "$idx_wt" ] || [ "$idx_check" -ge "$idx_approve" ]; then
  fail "the check-feature-list tool span must appear between worktree_create (line-idx ${idx_wt}) and review_gate_approve (line-idx ${idx_approve}); found at line-idx ${idx_check}"
fi

printf 'table-driven lifecycle emission and ordered trajectory honored\n'
