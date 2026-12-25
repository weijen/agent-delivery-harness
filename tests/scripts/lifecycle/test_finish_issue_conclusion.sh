#!/usr/bin/env bash
# Comprehensive finish-issue.sh closeout contract for issues
# #175, #290, #316, #320, #323, and #329.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
[ -x "${ROOT}/scripts/lifecycle/finish-issue.sh" ] || {
  printf 'canonical lifecycle closeout implementation is missing\n' >&2
  exit 1
}

# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/fixture.sh"
fixture_repo --with-scripts lib/finish-lib.sh,lib/economics-report-lib.sh,lib/trace-lib.sh,log-handback.sh,check-trace-consistency.sh,lib/issue-lib.sh,start-issue.sh,finish-issue.sh,validation/check-feature-list.sh
# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/native-economics-fixture.sh"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

cat >"${BIN}/gh" <<'GH'
#!/usr/bin/env bash
if [ "${1:-}" = repo ] && [ "${2:-}" = view ]; then
  printf '{"nameWithOwner":"example/test","defaultBranchRef":{"name":"main"}}\n'
  exit 0
fi
if [ "${1:-}" = "issue" ] && [ "${2:-}" = "view" ]; then
  case "$*" in
    *"--json parent"*) printf '\n' ;;
    *) printf 'fixture issue\n' ;;
  esac
  exit 0
fi
if [ "${1:-}" = "pr" ] && [ "${2:-}" = "list" ]; then
  printf '%s\n' "${FAKE_GH_PR_JSON:-[]}"
  exit 0
fi
if [ "${1:-}" = "pr" ] && [ "${2:-}" = "view" ]; then
  printf '%s\n' "${FAKE_GH_PR_JSON:-[]}" | jq '.[0]'
  exit 0
fi
exit 1
GH
chmod +x "${BIN}/gh"

unset TRACE_ISSUE TRACE_PARENT_SPAN_ID REQUIRE_FEATURES_COMPLETE \
  REQUIRE_LOG_COMPLETE FORCE DELETE_BRANCH ABANDONED 2>/dev/null || true

COMPLETE_LIST='{"features":[{"id":"done","title":"Done","steps":[],"passes":true,"regression_sensor":"fixture","e2e_sensor":"fixture","blocked_on":null,"verification":"sensor","teeth_proof":{"kind":"red_first","evidence":"fixture"}}]}'

new_fixture() {
  local name="$1" issue="$2" main="" pad=""
  main="${TMP_DIR}/${name}"
  pad="$(printf '%02d' "$issue")"
  copy_fixture_scripts "$main"
  (
    cd "$main"
    PATH="$BIN" SKIP_INIT=1 ./scripts/start-issue.sh "$issue" SLUG=fixture
  ) >"${TMP_DIR}/${name}-start.out" 2>&1 \
    || { cat "${TMP_DIR}/${name}-start.out"; fail "${name}: start-issue failed"; }

  printf '%s\n' "$COMPLETE_LIST" \
    >"${main}/.worktrees/issue-${pad}/.copilot-tracking/issues/issue-${pad}/feature_list.json"
  cat >"${main}/.worktrees/issue-${pad}/.copilot-tracking/issues/issue-${pad}/progress.md" <<PROGRESS
# Issue ${issue} progress

Status: implementation complete.

- Branch: \`feature/issue-${pad}-fixture\`

## Action Log

- _Record conductor handbacks, subagent actions, review verdicts, and recovery notes here._
The **conductor authors** \`feature_list.json\` — but only *after* the
\`planning-subagent\` plan is approved and the human-input gate has resolved
every Open Question. The planning-subagent never writes this breakdown. Once it
is populated (each feature carrying its \`regression_sensor\`/\`e2e_sensor\`),
work one \`passes:false\` item at a time (see harness §3 and docs/HARNESS.md
step 4).
- Authored closeout note must survive.
PROGRESS

  mkdir -p "${main}/.copilot-tracking/issues/issue-${pad}"
  cat >"${main}/.copilot-tracking/issues/issue-${pad}/trace.jsonl" <<TRACE
{"schema_version":1,"timestamp":"2026-05-01T10:00:00Z","span":"agent","harness.issue":${issue},"harness.version":"test","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"code-review-subagent","harness.lifecycle_step":"review_verdict","harness.feature_id":"done","harness.outcome":"pass"}
TRACE
  NEW_MAIN="$main"
  NEW_PAD="$pad"
}

run_finish() {
  local main="$1" issue="$2" output="$3"
  shift 3
  mkdir -p "${TMP_DIR}/unrelated/nested"
  (
    cd "${TMP_DIR}/unrelated/nested"
    PATH="${FINISH_PATH:-$BIN}" "$@" "${main}/${FINISH_ENTRY:-scripts/finish-issue.sh}" "$issue" SLUG=fixture
  ) >"$output" 2>&1
}

assert_contains() {
  grep -Fq -- "$2" "$1" || {
    cat "$1" >&2
    fail "expected $1 to contain: $2"
  }
}

assert_absent() {
  if grep -Fq -- "$2" "$1"; then
    cat "$1" >&2
    fail "expected $1 not to contain: $2"
  fi
}

# A renderer update must not strand historical scaffold text at closeout.
new_fixture scaffold-versions 54
(
  # shellcheck source=/dev/null
  source "${ROOT}/scripts/lib/issue-lib.sh"
  # shellcheck source=/dev/null
  source "${ROOT}/scripts/lib/finish-lib.sh"
  progress_scaffold_guidance() {
    printf '%s\n' 'Current fixture guidance.' 'Next fixture step.'
  }
  progress="${NEW_MAIN}/.worktrees/issue-54/.copilot-tracking/issues/issue-54/progress.md"
  progress_scaffold_guidance >>"$progress"
  printf '%s\n' 'Current fixture guidance.' 'User changed this line.' >>"$progress"
  finish__strip_scaffold_cruft "$progress" || fail "versioned scaffold cleanup failed"
  assert_absent "$progress" 'The **conductor authors**'
  assert_absent "$progress" 'Next fixture step.'
  assert_contains "$progress" '- Authored closeout note must survive.'
  assert_contains "$progress" 'Current fixture guidance.'
  assert_contains "$progress" 'User changed this line.'

  printf '%s\n%s' 'Current fixture guidance.' 'Authored final line without newline.' >"$progress"
  finish__strip_scaffold_cruft "$progress" || fail "authored EOF cleanup failed"
  assert_contains "$progress" 'Authored final line without newline.'
)

# Happy path: authoritative merge evidence produces one durable conclusion,
# migrates and sanitizes progress, clears issue state, and tears down the
# worktree with a terminal lifecycle span.
new_fixture happy 41
MAIN="$NEW_MAIN"
PAD="$NEW_PAD"
mkdir -p "${MAIN}/.copilot-tracking/issues/issue-${PAD}/.hook-state"
printf 'orphan\n' >"${MAIN}/.copilot-tracking/issues/issue-${PAD}/.hook-state/session-a-tool-b"
printf '{"summary_schema_version":1,"finished":false}\n' \
  >"${MAIN}/.copilot-tracking/issues/issue-${PAD}/trace-summary.json"
FAKE_GH_PR_JSON='[{"headRefName":"feature/issue-41-fixture","state":"MERGED","mergedAt":"2026-05-01T12:30:00Z","number":441}]' \
  FINISH_ENTRY=scripts/lifecycle/finish-issue.sh run_finish "$MAIN" 41 "${TMP_DIR}/happy.out" env FORCE=1 \
  || { cat "${TMP_DIR}/happy.out"; fail "happy: finish unexpectedly failed"; }
[ ! -e "${MAIN}/.worktrees/issue-${PAD}" ] || fail "happy: worktree must be removed"
PROGRESS="${MAIN}/.copilot-tracking/issues/issue-${PAD}/progress.md"
SUMMARY="${MAIN}/.copilot-tracking/issues/issue-${PAD}/trace-summary.json"
assert_contains "$PROGRESS" 'Conclusion: merged; review verdict: APPROVED.'
[ "$(grep -c '^Conclusion:' "$PROGRESS")" -eq 1 ] \
  || fail "happy: conclusion must be written exactly once"
assert_absent "$PROGRESS" 'Status:'
assert_absent "$PROGRESS" '- _Record conductor handbacks'
assert_absent "$PROGRESS" 'The **conductor authors**'
assert_contains "$PROGRESS" '- Authored closeout note must survive.'
assert_absent "$PROGRESS" '## Delivery economics (auto-stamped, trace-derived)'
assert_absent "${TMP_DIR}/happy.out" '## Delivery economics (auto-stamped, trace-derived)'
[ ! -e "${MAIN}/.copilot-tracking/issues/issue-${PAD}/.hook-state" ] \
  || fail "happy: issue-scoped hook state must be removed"
jq -e '.finished == false' "$SUMMARY" >/dev/null \
  || { cat "$SUMMARY"; fail "happy: retired reporter must not rewrite the historical summary"; }
[ "$(jq -es 'length' "$SUMMARY")" -eq 1 ] \
  || fail "happy: summary must contain exactly one JSON document"
TRACE="${MAIN}/.copilot-tracking/issues/issue-${PAD}/trace.jsonl"
[ "$(jq -nRr '[inputs | fromjson? | objects |
  select(.span == "lifecycle" and .["harness.lifecycle_step"] == "finish")] |
  length' < "$TRACE")" -eq 1 ] \
  || fail "happy: exactly one terminal finish lifecycle span must survive"
if jq -e 'select(.span == "lifecycle" and .["harness.lifecycle_step"] == "finish") |
  [keys[] | select(startswith("harness.economics."))] | length > 0' "$TRACE" >/dev/null; then
  fail "happy: terminal finish span must not carry analytics attributes"
fi

# #316: absent authoritative merged-PR evidence must refuse before teardown or
# conclusion mutation.
new_fixture no-pr 42
MAIN="$NEW_MAIN"
for entry in scripts/finish-issue.sh scripts/lifecycle/finish-issue.sh; do
  if (cd "${TMP_DIR}/unrelated/nested" && PATH="$BIN" \
    "${MAIN}/.worktrees/issue-42/${entry}" 42 SLUG=fixture) >"${TMP_DIR}/linked-refusal.out" 2>&1; then
    fail "linked checkout must not close itself"
  fi
  assert_contains "${TMP_DIR}/linked-refusal.out" 'main checkout, not from a worktree'
  [ -d "${MAIN}/.worktrees/issue-42" ] || fail "linked refusal removed the worktree"
  [ ! -e "${MAIN}/.copilot-tracking/issues/issue-42/progress.md" ] \
    || fail "linked refusal migrated progress before its checkout guard"
done
if FAKE_GH_PR_JSON='[]' run_finish "$MAIN" 42 "${TMP_DIR}/no-pr.out" env; then
  fail "no-pr: finish must reject absent merged-PR evidence"
fi
[ -d "${MAIN}/.worktrees/issue-42" ] || fail "no-pr: worktree must remain"
PROGRESS="${MAIN}/.worktrees/issue-42/.copilot-tracking/issues/issue-42/progress.md"
assert_contains "$PROGRESS" 'Status: implementation complete.'
assert_absent "$PROGRESS" 'Conclusion:'

# A readable record without Status is malformed, not a permission failure.
new_fixture missing-status 55
MAIN="$NEW_MAIN"
PROGRESS="${MAIN}/.worktrees/issue-55/.copilot-tracking/issues/issue-55/progress.md"
sed -i.bak '/^Status:/d' "$PROGRESS"
rm -f "${PROGRESS}.bak"
cp "$PROGRESS" "${TMP_DIR}/missing-status.before"
if FAKE_GH_PR_JSON='[{"headRefName":"feature/issue-55-fixture","state":"MERGED","mergedAt":"2026-05-01T12:30:00Z","number":455}]' \
  run_finish "$MAIN" 55 "${TMP_DIR}/missing-status.out" env FORCE=1; then
  fail "missing-status: malformed progress must block"
fi
assert_contains "${TMP_DIR}/missing-status.out" 'Expected a Status: line; none found.'
assert_absent "${TMP_DIR}/missing-status.out" 'missing, unsafe, or unwritable'
[ -d "${MAIN}/.worktrees/issue-55" ] || fail "missing-status: worktree must remain"
cmp "$PROGRESS" "${TMP_DIR}/missing-status.before" \
  || fail "missing-status: authored progress changed"

# A matching terminal conclusion needs no in-flight Status line.
new_fixture matching-conclusion 56
MAIN="$NEW_MAIN"
PROGRESS="${MAIN}/.worktrees/issue-56/.copilot-tracking/issues/issue-56/progress.md"
sed -i.bak 's/^Status:.*$/Conclusion: merged; review verdict: APPROVED./' "$PROGRESS"
rm -f "${PROGRESS}.bak"
FAKE_GH_PR_JSON='[{"headRefName":"feature/issue-56-fixture","state":"MERGED","mergedAt":"2026-05-01T12:30:00Z","number":456}]' \
  run_finish "$MAIN" 56 "${TMP_DIR}/matching-conclusion.out" env FORCE=1 \
  || { cat "${TMP_DIR}/matching-conclusion.out"; fail "matching-conclusion: finish failed"; }
[ ! -e "${MAIN}/.worktrees/issue-56" ] || fail "matching-conclusion: worktree remains"
[ "$(grep -c '^Conclusion:' "${MAIN}/.copilot-tracking/issues/issue-56/progress.md")" -eq 1 ] \
  || fail "matching-conclusion: terminal record duplicated"

# #323: a different pre-existing conclusion is immutable.
new_fixture write-once 43
MAIN="$NEW_MAIN"
PROGRESS="${MAIN}/.worktrees/issue-43/.copilot-tracking/issues/issue-43/progress.md"
sed -i.bak 's/^Status:.*$/Conclusion: abandoned; review verdict: NEEDS_REVISION./' "$PROGRESS"
rm -f "${PROGRESS}.bak"
if FAKE_GH_PR_JSON='[{"headRefName":"feature/issue-43-fixture","state":"MERGED","mergedAt":"2026-05-01T12:30:00Z","number":443}]' \
  run_finish "$MAIN" 43 "${TMP_DIR}/write-once.out" env FORCE=1; then
  fail "write-once: a different conclusion must block"
fi
[ -d "${MAIN}/.worktrees/issue-43" ] || fail "write-once: worktree must remain"
assert_contains "$PROGRESS" 'Conclusion: abandoned; review verdict: NEEDS_REVISION.'

# Residual scaffold placeholders remain a hard closeout refusal.
new_fixture placeholder 44
MAIN="$NEW_MAIN"
PROGRESS="${MAIN}/.worktrees/issue-44/.copilot-tracking/issues/issue-44/progress.md"
printf 'TODO(fill this)\n' >>"$PROGRESS"
if run_finish "$MAIN" 44 "${TMP_DIR}/placeholder.out" env ABANDONED=1 FORCE=1; then
  fail "placeholder: residual placeholder must block"
fi
[ -d "${MAIN}/.worktrees/issue-44" ] || fail "placeholder: worktree must remain"
assert_absent "$PROGRESS" 'Conclusion:'

# #290: an unsafe durable migration destination blocks before teardown.
new_fixture migration-refusal 45
MAIN="$NEW_MAIN"
mkdir -p "${TMP_DIR}/outside"
rm -rf "${MAIN}/.copilot-tracking/issues/issue-45"
ln -s "${TMP_DIR}/outside" "${MAIN}/.copilot-tracking/issues/issue-45"
if run_finish "$MAIN" 45 "${TMP_DIR}/migration-refusal.out" env ABANDONED=1 FORCE=1; then
  fail "migration-refusal: unsafe destination must block"
fi
[ -d "${MAIN}/.worktrees/issue-45" ] || fail "migration-refusal: worktree must remain"

# A symlink at the progress leaf must block migration without touching its target.
new_fixture migration-leaf 49
MAIN="$NEW_MAIN"
OUTSIDE="${TMP_DIR}/progress-outside"
printf 'do not overwrite\n' >"$OUTSIDE"
ln -s "$OUTSIDE" "${MAIN}/.copilot-tracking/issues/issue-49/progress.md"
if run_finish "$MAIN" 49 "${TMP_DIR}/migration-leaf.out" env ABANDONED=1 FORCE=1; then
  fail "migration-leaf: symlink destination must block"
fi
[ -d "${MAIN}/.worktrees/issue-49" ] || fail "migration-leaf: worktree must remain"
[ "$(cat "$OUTSIDE")" = "do not overwrite" ] \
  || fail "migration-leaf: unrelated destination was overwritten"

# economics_stamp_into independently rejects symlinks even without migration.
ECON_LINK="${TMP_DIR}/economics-progress"
ln -s "$OUTSIDE" "$ECON_LINK"
(
  # shellcheck source=/dev/null
  source "${ROOT}/scripts/lib/economics-report-lib.sh"
  economics_stamp_into "$ECON_LINK" 'unsafe block'
) >"${TMP_DIR}/economics-symlink.out" 2>&1
[ "$(cat "$OUTSIDE")" = "do not overwrite" ] \
  || fail "economics-symlink: unrelated destination was overwritten"
assert_contains "${TMP_DIR}/economics-symlink.out" 'is a symlink'

# #91: surface git's own dirty-worktree error and retain the FORCE hint.
new_fixture worktree-error 47
MAIN="$NEW_MAIN"
printf 'uncommitted\n' >"${MAIN}/.worktrees/issue-47/dirty.txt"
if run_finish "$MAIN" 47 "${TMP_DIR}/worktree-error.out" env ABANDONED=1; then
  fail "worktree-error: dirty worktree removal must fail"
fi
[ -d "${MAIN}/.worktrees/issue-47" ] || fail "worktree-error: worktree must remain"
grep -qi 'contains modified or untracked files' "${TMP_DIR}/worktree-error.out" \
  || { cat "${TMP_DIR}/worktree-error.out"; fail "worktree-error: git reason missing"; }
assert_contains "${TMP_DIR}/worktree-error.out" 'FORCE=1'

new_squash_fixture() {
  local issue="$1" main="" wt="" branch="" origin=""
  new_fixture "squash-${issue}" "$issue"
  main="$NEW_MAIN"
  wt="${main}/.worktrees/issue-${issue}"
  branch="feature/issue-${issue}-fixture"
  origin="${main}.origin.git"
  git init -q --bare "$origin"
  if git -C "$main" remote get-url origin >/dev/null 2>&1; then
    git -C "$main" remote set-url origin "$origin"
  else
    git -C "$main" remote add origin "$origin"
  fi
  printf 'implemented feature\n' >"${wt}/feature.txt"
  git -C "$wt" add feature.txt
  git -C "$wt" -c commit.gpgsign=false commit -q -m feature
  SQUASH_HEAD="$(git -C "$wt" rev-parse HEAD)"
  git -C "$main" merge --squash "$branch" >/dev/null
  git -C "$main" -c commit.gpgsign=false commit -q -m squash
  SQUASH_MERGE="$(git -C "$main" rev-parse HEAD)"
  git -C "$main" push -q origin HEAD:refs/heads/main
  git -C "$main" branch --set-upstream-to=origin/main "$branch" >/dev/null
  mkdir -p "${main}/.copilot-tracking/review-gate/issue-${issue}"
  printf '%s\nfixture-contribution\n' "$SQUASH_HEAD" \
    >"${main}/.copilot-tracking/review-gate/issue-${issue}/approved-head"
  SQUASH_PR="$(jq -nc --arg branch "$branch" --arg head "$SQUASH_HEAD" \
    --arg merge "$SQUASH_MERGE" --argjson number "$issue" \
    '[{headRefName:$branch,headRefOid:$head,baseRefName:"main",state:"MERGED",
       mergedAt:"2026-05-01T12:30:00Z",number:$number,mergeCommit:{oid:$merge},
       headRepository:{nameWithOwner:"example/test"},isCrossRepository:false}]')"
}

# Resume the same real closeout after removal but before branch cleanup.
new_squash_fixture 70
MAIN="$NEW_MAIN"
TRACE="${MAIN}/.copilot-tracking/issues/issue-70/trace.jsonl"
jq -nc --arg merge "$SQUASH_MERGE" \
  '{span:"lifecycle","harness.issue":70,"harness.lifecycle_step":"pr_merge",
    "harness.outcome":"pass","harness.pr_number":70,
    "harness.merge_state":"MERGED","harness.merge_sha":$merge}' >>"$TRACE"
git -C "$MAIN" worktree add -q --force "${MAIN}/remaining-worktree" feature/issue-70-fixture
if FAKE_GH_PR_JSON="$SQUASH_PR" run_finish "$MAIN" 70 "${TMP_DIR}/retry-first.out" env DELETE_BRANCH=1; then
  fail "retry-first: checked-out branch cleanup must fail"
fi
[ ! -e "${MAIN}/.worktrees/issue-70" ] || fail "retry-first: primary worktree remains"
PROGRESS="${MAIN}/.copilot-tracking/issues/issue-70/progress.md"
cp "$PROGRESS" "${TMP_DIR}/retry-progress.before"
git -C "$MAIN" worktree remove "${MAIN}/remaining-worktree"
# The API returns a different title-derived slug; no explicit slug on retry.
if ! (cd "$MAIN" && PATH="$BIN" FAKE_GH_PR_JSON="$SQUASH_PR" DELETE_BRANCH=1 \
  ./scripts/finish-issue.sh 70) >"${TMP_DIR}/retry-second.out" 2>&1; then
  cat "${TMP_DIR}/retry-second.out"
  fail "retry-second: verified remaining cleanup failed"
fi
cmp "$PROGRESS" "${TMP_DIR}/retry-progress.before" || fail "retry rewrote durable progress"
if git -C "$MAIN" show-ref --verify --quiet refs/heads/feature/issue-70-fixture; then
  fail "retry did not delete original branch"
fi
FAKE_GH_PR_JSON="$SQUASH_PR" run_finish "$MAIN" 70 "${TMP_DIR}/retry-third.out" env DELETE_BRANCH=1 \
  || { cat "${TMP_DIR}/retry-third.out"; fail "completed retry failed"; }
cmp "$PROGRESS" "${TMP_DIR}/retry-progress.before" || fail "completed retry rewrote durable progress"
[ "$(jq -s '[.[] | select(.["harness.lifecycle_step"] == "pr_merge")] | length' "$TRACE")" -eq 1 ] \
  || fail "retry fabricated another merge"
assert_absent "${TMP_DIR}/retry-second.out" 'worktree progress.md not found'

# Snapshot only after real closeout has removed the linked worktree.
issue=71
new_squash_fixture "$issue"
retry_seed="$NEW_MAIN"
retry_pr="$SQUASH_PR"
jq -nc --arg merge "$SQUASH_MERGE" --argjson issue "$issue" \
  '{span:"lifecycle","harness.issue":$issue,"harness.lifecycle_step":"pr_merge",
    "harness.outcome":"pass","harness.pr_number":$issue,
    "harness.merge_state":"MERGED","harness.merge_sha":$merge}' \
  >>"${retry_seed}/.copilot-tracking/issues/issue-${issue}/trace.jsonl"
FAKE_GH_PR_JSON="$retry_pr" run_finish "$retry_seed" "$issue" "${TMP_DIR}/retry-setup.out" env \
  || { cat "${TMP_DIR}/retry-setup.out"; fail "retry setup failed"; }

for scenario in missing-progress missing-conclusion conflicting-conclusion missing-identity changed-merge moved-branch unsafe-progress; do
  MAIN="${TMP_DIR}/retry-${scenario}"
  cp -R "$retry_seed" "$MAIN"
  cp -R "${retry_seed}.origin.git" "${MAIN}.origin.git"
  git -C "$MAIN" remote set-url origin "${MAIN}.origin.git"
  SQUASH_PR="$retry_pr"
  TRACE="${MAIN}/.copilot-tracking/issues/issue-${issue}/trace.jsonl"
  PROGRESS="${MAIN}/.copilot-tracking/issues/issue-${issue}/progress.md"
  case "$scenario" in
    missing-progress) rm "$PROGRESS"; reason='saved progress.md is missing or unsafe' ;;
    missing-conclusion) sed -i.bak '/^Conclusion:/d' "$PROGRESS"; reason='saved Conclusion is missing or conflicting' ;;
    conflicting-conclusion) sed -i.bak 's/^Conclusion:.*/Conclusion: abandoned; review verdict: APPROVED./' "$PROGRESS"; reason='saved Conclusion is missing or conflicting' ;;
    missing-identity)
      jq -c 'select(.["harness.lifecycle_step"] != "pr_merge")' "$TRACE" >"${TRACE}.new"
      mv "${TRACE}.new" "$TRACE"; reason='saved merge identity is missing or invalid'
      ;;
    changed-merge) SQUASH_PR="$(jq --arg sha "$SQUASH_HEAD" '.[0].mergeCommit.oid = $sha' <<<"$SQUASH_PR")"; reason='saved merge identity conflicts with GitHub' ;;
    moved-branch)
      later="$(git -C "$MAIN" commit-tree "${SQUASH_HEAD}^{tree}" -p "$SQUASH_HEAD" -m later-work)"
      git -C "$MAIN" update-ref "refs/heads/feature/issue-${issue}-fixture" "$later"; reason='branch head moved'
      ;;
    unsafe-progress)
      mv "$PROGRESS" "${TMP_DIR}/retry-outside"
      ln -s "${TMP_DIR}/retry-outside" "$PROGRESS"; reason='saved progress.md is missing or unsafe'
      ;;
  esac
  rm -f "${PROGRESS}.bak"
  [ ! -f "$PROGRESS" ] || cp "$PROGRESS" "${TMP_DIR}/refusal-progress.before"
  retained_head="$(git -C "$MAIN" rev-parse "refs/heads/feature/issue-${issue}-fixture")"
  if FAKE_GH_PR_JSON="$SQUASH_PR" run_finish "$MAIN" "$issue" "${TMP_DIR}/retry-${scenario}.out" env DELETE_BRANCH=1; then
    fail "${scenario}: unsafe retry succeeded"
  fi
  assert_contains "${TMP_DIR}/retry-${scenario}.out" "$reason"
  [ "$(git -C "$MAIN" rev-parse "refs/heads/feature/issue-${issue}-fixture")" = "$retained_head" ] \
    || fail "${scenario}: retry discarded branch"
  [ ! -f "$PROGRESS" ] || cmp "$PROGRESS" "${TMP_DIR}/refusal-progress.before" \
    || fail "${scenario}: retry rewrote saved progress"
done

new_squash_fixture 60
MAIN="$NEW_MAIN"
FAKE_GH_PR_JSON="$SQUASH_PR" run_finish "$MAIN" 60 "${TMP_DIR}/squash-cleanup.out" env DELETE_BRANCH=1 \
  || { cat "${TMP_DIR}/squash-cleanup.out"; fail "verified squash cleanup failed"; }
if git -C "$MAIN" show-ref --verify --quiet refs/heads/feature/issue-60-fixture; then
  fail "verified squash branch remains"
fi

for scenario in wrong-base wrong-merge missing-approval moved-head checked-out missing-merge wrong-repository wrong-approval; do
  case "$scenario" in
    wrong-base) issue=61; reason='PR base' ;;
    wrong-merge) issue=62; reason='merge commit' ;;
    missing-approval) issue=63; reason='review approval' ;;
    moved-head) issue=64; reason='branch head moved' ;;
    checked-out) issue=65; reason='checked out' ;;
    missing-merge) issue=67; reason='merged-PR evidence' ;;
    wrong-repository) issue=68; reason='merged-PR evidence' ;;
    wrong-approval) issue=69; reason='review approval' ;;
  esac
  new_squash_fixture "$issue"
  MAIN="$NEW_MAIN"
  case "$scenario" in
    wrong-base) SQUASH_PR="$(jq '.[0].baseRefName = "develop"' <<<"$SQUASH_PR")" ;;
    wrong-merge) SQUASH_PR="$(jq --arg sha "$SQUASH_HEAD" '.[0].mergeCommit.oid = $sha' <<<"$SQUASH_PR")" ;;
    missing-approval) rm "${MAIN}/.copilot-tracking/review-gate/issue-${issue}/approved-head" ;;
    moved-head)
      git -C "${MAIN}/.worktrees/issue-${issue}" -c commit.gpgsign=false commit -q --allow-empty -m later-work
      ;;
    checked-out) git -C "$MAIN" worktree add -q --force "${MAIN}/another-worktree" "feature/issue-${issue}-fixture" ;;
    missing-merge) SQUASH_PR="$(jq '.[0].mergeCommit = null' <<<"$SQUASH_PR")" ;;
    wrong-repository) SQUASH_PR="$(jq '.[0].headRepository.nameWithOwner = "example/other"' <<<"$SQUASH_PR")" ;;
    wrong-approval)
      printf '%s\nfixture-contribution\n' "$SQUASH_MERGE" \
        >"${MAIN}/.copilot-tracking/review-gate/issue-${issue}/approved-head"
      ;;
  esac
  retained_head="$(git -C "$MAIN" rev-parse "refs/heads/feature/issue-${issue}-fixture")"
  if FAKE_GH_PR_JSON="$SQUASH_PR" run_finish "$MAIN" "$issue" "${TMP_DIR}/${scenario}.out" env DELETE_BRANCH=1; then
    fail "${scenario}: unsafe cleanup succeeded"
  fi
  assert_contains "${TMP_DIR}/${scenario}.out" "$reason"
  [ "$(git -C "$MAIN" rev-parse "refs/heads/feature/issue-${issue}-fixture")" = "$retained_head" ] \
    || fail "${scenario}: branch was changed or removed"
done

new_squash_fixture 66
MAIN="$NEW_MAIN"
race_sha="$(git -C "$MAIN" -c user.name=Fixture -c user.email=fixture@example.invalid \
  commit-tree "${SQUASH_HEAD}^{tree}" -p "$SQUASH_HEAD" -m concurrent-work)"
mkdir -p "${TMP_DIR}/race-bin"
cat >"${TMP_DIR}/race-bin/git" <<'RACE_GIT'
#!/usr/bin/env bash
if [ "${1:-}" = update-ref ] && [ "${2:-}" = -d ] && [ "${3:-}" = "${RACE_REF:?}" ]; then
  "$REAL_GIT" update-ref "$RACE_REF" "$RACE_SHA" || exit 1
fi
exec "$REAL_GIT" "$@"
RACE_GIT
chmod +x "${TMP_DIR}/race-bin/git"
if FAKE_GH_PR_JSON="$SQUASH_PR" FINISH_PATH="${TMP_DIR}/race-bin:${BIN}" \
  run_finish "$MAIN" 66 "${TMP_DIR}/concurrent-head.out" env DELETE_BRANCH=1 \
  REAL_GIT="$(command -v git)" RACE_REF=refs/heads/feature/issue-66-fixture RACE_SHA="$race_sha"; then
  fail "concurrent-head: moved ref was deleted"
fi
[ "$(git -C "$MAIN" rev-parse refs/heads/feature/issue-66-fixture)" = "$race_sha" ] \
  || fail "concurrent-head: concurrent work was not preserved"

printf 'finish-issue consolidated closeout contract honored\n'
