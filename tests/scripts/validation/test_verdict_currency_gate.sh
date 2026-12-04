#!/usr/bin/env bash
# test_verdict_currency_gate.sh — regression sensor for issue #447: approve
# must refuse when the newest per-feature review verdict does not cover HEAD's
# product content (the Unilever issue-21 sequence: 14 approvals rode on 3
# verdicts stamped hours earlier — 11 PRs of unreviewed code).
#
# One long, sequentially-mutated fixture repo (test_review_gate.sh pattern):
#   S1 verdict-at-head        verdict reviewed_sha == HEAD => approve passes
#   S2 stale-verdict          product commit after the verdict => approve
#                             refused, marker untouched (issue-21 sequence)
#   S3 repair-at-head         appending a repair verdict at HEAD => passes
#   S4 bookkeeping-carry      .copilot-tracking-only commit => passes
#   S5 rebase-carry           content-preserving rebase onto advanced
#                             origin/main => passes
#   S6 legacy-no-sha          newest verdict without reviewed_sha => passes
#                             (legacy tolerance) with a warning
#   S7 unknown-sha            newest verdict naming an unknown commit =>
#                             refused fail-closed
#
# Exit: 0 all scenarios pass · 1 otherwise.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/fixture.sh"
fixture_repo --with-scripts validation/review-gate.sh,log-handback.sh
TMP_DIR="$FIXTURE_TMP_DIR"
REPO="$FIXTURE_REPO"

# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/tap.sh"

_sfail=0
fail() {
  printf '# %s\n' "$*" >&2
  _sfail=1
}
emit() {
  if [ "$_sfail" -eq 0 ]; then tap_ok "$1"; else tap_not_ok "$1"; fi
  _sfail=0
}

cd "$REPO"
export TRACE_ISSUE=1

# Origin with main so _content_patch_id has a merge-base anchor; feature branch
# so the run models the real approve context.
git clone -q --bare "$REPO" "${TMP_DIR}/origin.git"
git remote add origin "${TMP_DIR}/origin.git"
git fetch -q origin main
git checkout -q -b feature/issue-01-fixture

TRACK_DIR="${REPO}/.copilot-tracking/issues/issue-01"
MARKER="${REPO}/.copilot-tracking/review-gate/issue-01/approved-head"
mkdir -p "$TRACK_DIR"

write_feature_list() {
  cat > "${TRACK_DIR}/feature_list.json" <<'JSON'
{
  "issue": 1,
  "features": [
    { "id": "F1", "title": "fixture feature", "steps": [], "passes": true, "verification": "fixture" }
  ]
}
JSON
}

# write_verdict <reviewed_sha_or_empty> [review_mode] — rewrite the trace with
# a single newest verdict for F1. Empty sha writes a legacy span without the
# reviewed_sha attribute.
write_verdict() {
  local sha="${1:-}" mode="${2:-full}"
  if [ -n "$sha" ]; then
    printf '{"schema_version":1,"timestamp":"2026-08-08T00:00:00Z","span":"agent","harness.issue":1,"harness.version":"0.0.0-test","span_id":"a000000000000001","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"F1","harness.outcome":"pass","harness.review_mode":"%s","harness.repair_scope":"F1","harness.reviewed_sha":"%s"}\n' \
      "$mode" "$sha" > "${TRACK_DIR}/trace.jsonl"
  else
    printf '{"schema_version":1,"timestamp":"2026-08-08T00:00:00Z","span":"agent","harness.issue":1,"harness.version":"0.0.0-test","span_id":"a000000000000002","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"F1","harness.outcome":"pass"}\n' \
      > "${TRACK_DIR}/trace.jsonl"
  fi
}

append_verdict() {
  local sha="$1" mode="${2:-repair}" outcome="${3:-pass}"
  printf '{"schema_version":1,"timestamp":"2026-08-08T00:10:00Z","span":"agent","harness.issue":1,"harness.version":"0.0.0-test","span_id":"a000000000000003","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"F1","harness.outcome":"%s","harness.review_mode":"%s","harness.repair_scope":"F1","harness.reviewed_sha":"%s"}\n' \
    "$outcome" "$mode" "$sha" >> "${TRACK_DIR}/trace.jsonl"
}

approve() {
  bash scripts/validation/review-gate.sh approve >"${TMP_DIR}/approve.out" 2>&1
}

# --- S1 verdict-at-head -------------------------------------------------------
printf 'message="value one"\n' > product.txt
git add product.txt
git commit -q -m "feat: product v1"
write_feature_list
write_verdict "$(git rev-parse HEAD)"

if ! approve; then
  fail "S1: approve with verdict at HEAD should pass"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
[ -f "$MARKER" ] || fail "S1: approved-head marker missing"
emit "verdict at HEAD passes"

reviewed="$(git rev-parse HEAD)"
unrelated="$(git commit-tree 'HEAD^{tree}' -m 'same files, unrelated history')"
write_verdict "$unrelated"
if approve; then fail "equal trees without a common base retained a cross-history verdict"; fi
write_verdict "$reviewed"

git checkout -qb feature/issue-01-whitespace HEAD^
printf 'message="value  one"\n' > product.txt
git add product.txt
git commit -qm "feat: different literal on same base"
if approve; then fail "altered string literal reused the original verdict"; fi
git checkout -q feature/issue-01-fixture

# --- S2 stale-verdict (the issue-21 sequence) ---------------------------------
marker_before="$(cat "$MARKER")"
printf 'v2\n' > product.txt
git add product.txt
git commit -q -m "feat: product v2 (unreviewed)"

if approve; then
  fail "S2: approve must refuse — product content changed since the verdict"
fi
grep -q 'verdict currency' "${TMP_DIR}/approve.out" \
  || fail "S2: refusal must name the verdict currency gate"
[ "$(cat "$MARKER")" = "$marker_before" ] \
  || fail "S2: refused approve must not touch the marker"
emit "stale verdict refused, marker untouched"

# --- S3 repair verdict at HEAD ------------------------------------------------
append_verdict "$(git rev-parse HEAD)" repair
if ! approve; then
  fail "S3: approve after a repair verdict at HEAD should pass"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
emit "repair verdict at HEAD passes"

# --- S4 bookkeeping-only commit carries ---------------------------------------
printf 'progress note\n' >> "${TRACK_DIR}/progress.md"
git add -f "${TRACK_DIR}/progress.md"
git commit -q -m "chore: bookkeeping only"
git update-ref -d refs/remotes/origin/main

if ! approve; then
  fail "S4: bookkeeping-only commit must carry the verdict"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
emit "bookkeeping-only commit carries"

# --- S5 content-preserving rebase carries -------------------------------------
# Advance origin/main with an unrelated commit, then rebase the branch onto it.
git clone -q "${TMP_DIR}/origin.git" "${TMP_DIR}/origin-work"
git -C "${TMP_DIR}/origin-work" config user.name "Harness Test"
git -C "${TMP_DIR}/origin-work" config user.email "harness-test@example.invalid"
printf 'upstream\n' > "${TMP_DIR}/origin-work/upstream.txt"
git -C "${TMP_DIR}/origin-work" add upstream.txt
git -C "${TMP_DIR}/origin-work" commit -q -m "feat: upstream change"
git -C "${TMP_DIR}/origin-work" push -q origin main
git fetch -q origin main
git rebase -q origin/main

# The newest verdict still names the pre-rebase HEAD; the rebase preserved
# branch content, so the gate must carry.
if ! approve; then
  fail "S5: content-preserving rebase must carry the verdict"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
emit "content-preserving rebase carries"

# --- S6 legacy verdict without reviewed_sha -----------------------------------
write_verdict ""
if ! approve; then
  fail "S6: legacy verdict without reviewed_sha must be tolerated"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
grep -q 'legacy trace' "${TMP_DIR}/approve.out" \
  || fail "S6: legacy tolerance must warn"
emit "legacy verdict without reviewed_sha tolerated with warning"

# --- S7 unknown reviewed_sha refused ------------------------------------------
write_verdict "deadbeefdeadbeefdeadbeefdeadbeefdeadbeef"
if approve; then
  fail "S7: unknown reviewed_sha must refuse fail-closed"
fi
grep -q 'unknown commit' "${TMP_DIR}/approve.out" \
  || fail "S7: refusal must name the unknown commit"
emit "unknown reviewed_sha refused"

# --- S8 malformed trace line: tolerated for parsing, never disables the gate --
write_verdict "$(git rev-parse HEAD)"
printf 'NOT-JSON {broken\n' >> "${TRACK_DIR}/trace.jsonl"
if ! approve; then
  fail "S8: a malformed line beside a valid verdict at HEAD must still approve"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
printf 'v3\n' > product.txt
git add product.txt
git commit -q -m "feat: product v3 (unreviewed)"
if approve; then
  fail "S8: stale verdict must refuse even with a malformed line in the trace"
fi
grep -q 'verdict currency' "${TMP_DIR}/approve.out" \
  || fail "S8: refusal must come from the verdict currency gate, not a skip"
emit "malformed trace line never disables the gate"

# --- S9 approve from a subdirectory still sees root-level staleness -----------
mkdir -p sub
if (cd sub && bash ../scripts/validation/review-gate.sh approve >"${TMP_DIR}/approve.out" 2>&1); then
  fail "S9: approve from a subdirectory must refuse the same stale state"
fi
grep -q 'verdict currency' "${TMP_DIR}/approve.out" \
  || fail "S9: subdirectory refusal must come from the verdict currency gate"
emit "subdirectory approve refuses stale state"

# --- S10 a failing verdict at HEAD is not currency evidence -------------------
append_verdict "$(git rev-parse HEAD)" repair fail
if approve; then
  fail "S10: a fail-outcome verdict at HEAD must not satisfy the gate"
fi
grep -q 'verdict currency' "${TMP_DIR}/approve.out" \
  || fail "S10: refusal must come from the verdict currency gate"
emit "fail-outcome verdict at HEAD refused"

# --- S11 a ref name instead of a SHA is refused -------------------------------
write_verdict "HEAD"
if approve; then
  fail "S11: reviewed_sha 'HEAD' must refuse — refs self-compare current"
fi
grep -q 'not a full commit SHA' "${TMP_DIR}/approve.out" \
  || fail "S11: refusal must name the non-SHA identity"
emit "ref-name reviewed_sha refused"

# Two independently reviewed features; repairing F1 does not refresh F2.
printf 'independent\n' > independent.txt
git add independent.txt
git commit -q -m "feat: independent feature"
source_sha="$(git rev-parse HEAD)"
write_feature_list
jq '.features += [{"id":"F2","title":"independent feature","steps":[],"passes":true,"verification":"fixture"}]' \
  "${TRACK_DIR}/feature_list.json" > "${TMP_DIR}/features.json"
mv "${TMP_DIR}/features.json" "${TRACK_DIR}/feature_list.json"
write_verdict "$source_sha"
jq -c '."harness.feature_id" = "F2"' "${TRACK_DIR}/trace.jsonl" \
  > "${TMP_DIR}/f2-verdict.json"
cat "${TMP_DIR}/f2-verdict.json" >> "${TRACK_DIR}/trace.jsonl"
printf 'repair\n' >> product.txt
git add product.txt
git commit -q -m "fix: repair F1 only"
append_verdict "$(git rev-parse HEAD)"
if approve; then fail "unattested stale F2 must still refuse"; fi
emit "scoped repair alone cannot refresh another feature"

assessment="$(jq -cn --arg sha "$source_sha" '[{
  feature_id:"F2", reviewed_sha:$sha,
  rationale:"Reviewed every intervening change: only F1 product.txt changed; F2 independent.txt has no shared dependencies or changed contracts."
}]')"
TRACE_REVIEW_MODE=repair TRACE_REPAIR_SCOPE=F1 TRACE_REVIEW_EVENT_ID=scoped-repair \
  TRACE_CARRY_FORWARD="$assessment" \
  bash scripts/log-handback.sh conductor review_verdict F1 pass "F1 repair verified" \
  > "${TMP_DIR}/writer.out" 2>&1
cp "${TRACK_DIR}/trace.jsonl" "${TMP_DIR}/valid-carry.jsonl"
if ! approve; then
  fail "explicit current-candidate unaffected-F2 assessment should approve"
  sed 's/^/# /' "${TMP_DIR}/approve.out" >&2
fi
[ "$(jq -s '[.[] | select(."harness.feature_id" == "F2")] | length' "${TRACK_DIR}/trace.jsonl")" = 1 ] \
  || fail "carry must preserve the original F2 verdict, not synthesize a pass"
emit "explicit carry-forward permits scoped repair without restamping F2"

carry_refuses() {
  local description="$1" marker
  marker="$(cat "$MARKER")"
  if approve; then fail "$description"; fi
  grep -q 'verdict currency' "${TMP_DIR}/approve.out" \
    || fail "$description: expected currency rejection"
  [ "$(cat "$MARKER")" = "$marker" ] || fail "$description: marker changed"
}

# Hand-edited trace controls must fail closed even when bypassing the writer.
for mutation in \
  '."harness.carry_forward" = "not-json"' \
  '."harness.carry_forward" = "[]"' \
  '."harness.carry_forward" |= (fromjson | .[0].reviewed_sha = "HEAD" | tojson)' \
  '."harness.carry_forward" |= (fromjson | .[0].rationale = " " | tojson)' \
  '."harness.carry_forward" |= (fromjson | . + . | tojson)' \
  '."harness.carry_forward" |= (fromjson | .[0].feature_id = "F1" | tojson)' \
  '."harness.review_event_id" = ""' \
  '."harness.repair_scope" = "F1,F3"' \
  '."harness.reviewed_sha" = "0000000000000000000000000000000000000000"'; do
  jq -c "if has(\"harness.carry_forward\") then $mutation else . end" \
    "${TMP_DIR}/valid-carry.jsonl" > "${TRACK_DIR}/trace.jsonl"
  carry_refuses "invalid carry assessment ($mutation) must refuse"
done
emit "malformed and incomplete carry assessments cannot bypass approval"

jq -c --arg sha "$(git rev-parse HEAD)" '
  if has("harness.carry_forward") then
    ."harness.carry_forward" |= (fromjson | .[0].reviewed_sha = $sha | tojson)
  else . end' "${TMP_DIR}/valid-carry.jsonl" > "${TRACK_DIR}/trace.jsonl"
carry_refuses "carry source must match the original newest F2 passing verdict"
emit "carry source identity must match the original verdict"

cp "${TMP_DIR}/valid-carry.jsonl" "${TRACK_DIR}/trace.jsonl"
append_verdict "$(git rev-parse HEAD)" repair
carry_refuses "superseded repair events cannot supply carry assessments"
emit "carry requires the latest scoped verdicts to belong to its repair event"

cp "${TMP_DIR}/valid-carry.jsonl" "${TRACK_DIR}/trace.jsonl"
jq -c '."harness.outcome" = "fail"' "${TMP_DIR}/f2-verdict.json" \
  >> "${TRACK_DIR}/trace.jsonl"
carry_refuses "an unresolved F2 failure must not be bypassed by carry"
emit "carry cannot bypass a later failure on the carried feature"

cp "${TMP_DIR}/valid-carry.jsonl" "${TRACK_DIR}/trace.jsonl"
printf 'shared dependency change\n' > shared.txt
git add shared.txt
git commit -q -m "feat: unreviewed shared dependency"
append_verdict "$(git rev-parse HEAD)"
carry_refuses "a subsequent shared change needs a new impact assessment"
printf 'affected feature change\n' >> independent.txt
git add independent.txt
git commit -q -m "feat: unreviewed F2 change"
append_verdict "$(git rev-parse HEAD)"
carry_refuses "changed F2 content must not carry on a stale assessment"
emit "unreviewed shared and feature changes invalidate candidate-bound carry"

# --- S12 linked-worktree layout: feature_list in the worktree, trace at the ---
# main root (the live-run layout that produced Unilever issue-21). A gate that
# resolves both from the main root skips silently here — the F1 regression.
fixture_repo --worktree 1 --with-scripts validation/review-gate.sh
WT="$FIXTURE_WORKTREE"
MAIN="$FIXTURE_MAIN"
WT_TRACK="${WT}/.copilot-tracking/issues/issue-01"
MAIN_TRACK="${MAIN}/.copilot-tracking/issues/issue-01"
mkdir -p "$WT_TRACK" "$MAIN_TRACK"

cd "$WT"
printf 'wt-v1\n' > product.txt
git add product.txt
git commit -q -m "feat: worktree product v1"

cat > "${WT_TRACK}/feature_list.json" <<'JSON'
{
  "issue": 1,
  "features": [
    { "id": "F1", "title": "fixture feature", "steps": [], "passes": true, "verification": "fixture" }
  ]
}
JSON
printf '{"schema_version":1,"timestamp":"2026-08-08T00:00:00Z","span":"agent","harness.issue":1,"harness.version":"0.0.0-test","span_id":"a000000000000004","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"F1","harness.outcome":"pass","harness.review_mode":"full","harness.reviewed_sha":"%s"}\n' \
  "$(git rev-parse HEAD)" > "${MAIN_TRACK}/trace.jsonl"

if ! bash scripts/validation/review-gate.sh approve >"${FIXTURE_TMP_DIR}/approve.out" 2>&1; then
  fail "S12: worktree approve with verdict at HEAD should pass"
  sed 's/^/# /' "${FIXTURE_TMP_DIR}/approve.out" >&2
fi
grep -q 'verdict currency gate skipped' "${FIXTURE_TMP_DIR}/approve.out" \
  && fail "S12: the gate must FIND the split-layout artifacts, not skip"

printf 'wt-v2\n' > product.txt
git add product.txt
git commit -q -m "feat: worktree product v2 (unreviewed)"
if bash scripts/validation/review-gate.sh approve >"${FIXTURE_TMP_DIR}/approve.out" 2>&1; then
  fail "S12: stale verdict in the split layout must refuse, not skip-approve"
fi
grep -q 'verdict currency' "${FIXTURE_TMP_DIR}/approve.out" \
  || fail "S12: refusal must come from the verdict currency gate"
emit "linked-worktree split layout enforced (issue-21 regression)"

tap_done
