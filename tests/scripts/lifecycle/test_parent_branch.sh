#!/usr/bin/env bash
# A child issue starts from, is checked against, targets and is cleaned up
# against its parent branch (issue #642). Runs the real lifecycle scripts with
# a local origin; only GitHub is replaced.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
TMP_DIR="$(cd "$TMP_DIR" && pwd -P)"
trap 'rm -rf "${TMP_DIR}"' EXIT
PARENT=feature/issue-01-parent
CHILD=feature/issue-42-child
R="${TMP_DIR}/repo"
WT="${R}/.worktrees/issue-42"
ORIGIN="${TMP_DIR}/origin.git"

fail() {
  [ ! -f "${TMP_DIR}/out" ] || cat "${TMP_DIR}/out" >&2
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}
expect_ok() { "$@" >"${TMP_DIR}/out" 2>&1 || fail "expected success: $*"; }
expect_refusal() { # <message> <command...>
  local message="$1"
  shift
  if "$@" >"${TMP_DIR}/out" 2>&1; then fail "expected refusal: $*"; fi
  grep -Fq -- "$message" "${TMP_DIR}/out" || fail "missing message: ${message}"
}

unset TRACE_ISSUE TRACE_PARENT_SPAN_ID REQUIRE_FEATURES_COMPLETE FORCE DELETE_BRANCH \
  HARNESS_BASE_BRANCH COPILOT_AGENT_SESSION_ID 2>/dev/null || true
export SKIP_INIT=1 COPILOT_CLI_STATE_ROOT="${TMP_DIR}/native-empty"
# No background maintenance while the fixture copies repositories.
export GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=gc.auto GIT_CONFIG_VALUE_0=0 \
  GIT_CONFIG_KEY_1=maintenance.auto GIT_CONFIG_VALUE_1=false
export GH_CREATED="${TMP_DIR}/created" GH_RECORD="${TMP_DIR}/record.json"
export GH_PARENT_JSON="${TMP_DIR}/parent.json" GH_PARENT_ERROR="${TMP_DIR}/parent-error"
export MERGE_FIXTURE="${ROOT}/tests/scripts/lib/merge-evidence-fixture.sh"
printf '{"parent":null}\n' >"$GH_PARENT_JSON"

mkdir -p "${TMP_DIR}/bin"
mkdir -p "${R}/.github/workflows"
cp "${ROOT}/.github/workflows/harness-smoke.yml" "${R}/.github/workflows/"
mkdir -p "${R}/tests/evals/bin"
cp "${ROOT}/tests/evals/bin/validate-customization-frontmatter.sh" "${R}/tests/evals/bin/"
cat >"${TMP_DIR}/bin/gh" <<'SH'
#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$MERGE_FIXTURE"
if [ "$1" = api ] && [[ "$2" == *"/pulls/"* ]]; then
  merge_fixture_response "$@" | jq --slurpfile record "$GH_RECORD" '.base.ref = $record[0].baseRefName'
  exit
fi
merge_fixture_response "$@" && exit 0
case "$1 ${2:-}" in
  "issue view")
    case "$*" in
      *"--json parent"*)
        [ ! -f "$GH_PARENT_ERROR" ] || exit 1
        jq -r "$7" "$GH_PARENT_JSON"
        ;;
      *) echo 'Child fixture' ;;
    esac
    ;;
  "repo view") echo '{"nameWithOwner":"example/test","defaultBranchRef":{"name":"main"}}' ;;
  "pr create") printf '%s\n' "$@" >"$GH_CREATED" ;;
  "pr checks") printf 'harness-smoke\tpass\t1m\n' ;;
  "pr merge") exit 0 ;;
  "pr list") jq -s . "$GH_RECORD" ;;
  "pr view")
    [ -f "$GH_CREATED" ] || exit 1
    case "$*" in
      *headRefName*) cat "$GH_RECORD" ;;
      *baseRefName*) jq -r .baseRefName "$GH_RECORD" ;;
      *state,mergeCommit*) printf 'MERGED\t%s\n' "$(jq -r .mergeCommit.oid "$GH_RECORD")" ;;
      *) echo 123 ;;
    esac ;;
  *) exit 1 ;;
esac
SH
chmod +x "${TMP_DIR}/bin/gh"
cat >"${TMP_DIR}/bin/shellcheck" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = --version ]; then
  printf 'ShellCheck - shell script analysis tool\nversion: 0.11.0\n'
  exit 0
fi
exit 0
SH
chmod +x "${TMP_DIR}/bin/shellcheck"
export PATH="${TMP_DIR}/bin:${PATH}"

mkdir -p "${R}/tests/scripts"
cp -R "${ROOT}/scripts" "${ROOT}/schemas" "${ROOT}/profiles" "$R/"
rm -f "${R}/scripts/lib/github-identity-lib.sh"
printf '/.worktrees/\n.copilot-tracking/\n' >"${R}/.gitignore"
for area in main parent child; do
  cat >"${R}/tests/scripts/test_${area}_area.sh" <<SH
#!/usr/bin/env bash
# harness-sensor-trigger: relevant
# harness-sensor-depends: ${area}.txt
set -euo pipefail
[ -z "\${HARNESS_BASE_BRANCH:-}" ]
SH
  printf 'seed\n' >"${R}/${area}.txt"
done
git -C "$R" init -q -b main
git -C "$R" config user.name 'Harness Test'
git -C "$R" config user.email 'harness-test@example.invalid'
git -C "$R" config commit.gpgsign false
git -C "$R" add .
git -C "$R" commit -qm seed
git clone -q --bare "$R" "$ORIGIN"
# A push does not pass the settings above to the receiving repository.
git -C "$ORIGIN" config receive.autogc false
git -C "$R" remote add origin "$ORIGIN"

advance() { # <branch> <file> <text> — another worker pushes to origin
  local peer="${TMP_DIR}/peer"
  [ -d "$peer" ] || git clone -q "$ORIGIN" "$peer"
  git -C "$peer" config user.name Peer
  git -C "$peer" config user.email peer@example.invalid
  git -C "$peer" config commit.gpgsign false
  git -C "$peer" fetch -q origin
  git -C "$peer" checkout -qB "$1" "origin/$1"
  printf '%s\n' "$3" >"${peer}/$2"
  git -C "$peer" add "$2"
  git -C "$peer" commit -qm "$1: $3"
  git -C "$peer" push -q origin "$1"
}

cd "$R"
# --- Start ---------------------------------------------------------------------
expect_refusal "Parent branch ${PARENT} is not on origin" \
  env HARNESS_BASE_BRANCH="$PARENT" ./scripts/start-issue.sh 42 SLUG=child
[ ! -e "$WT" ] || fail "a missing parent still created a worktree"
if git show-ref --verify --quiet "refs/heads/${CHILD}"; then fail "a missing parent still created a branch"; fi
expect_refusal "Invalid parent branch" env HARNESS_BASE_BRANCH='--upload-pack=x' ./scripts/start-issue.sh 42 SLUG=child

printf '{"parent":{"number":1,"state":"OPEN"}}\n' >"$GH_PARENT_JSON"
expect_ok ./scripts/start-issue.sh 44 SLUG=child-without-parent-branch
[ "$(git -C "${R}/.worktrees/issue-44" rev-parse HEAD)" = "$(git rev-parse main)" ] \
  || fail "an open parent without a remote branch changed the default base"

git push -q origin "main:${PARENT}"
advance "$PARENT" parent.txt 'first child merged'
advance main main.txt 'unrelated main work'
expect_refusal "HARNESS_BASE_BRANCH=${PARENT} ./scripts/start-issue.sh 42" \
  ./scripts/start-issue.sh 42 SLUG=child
[ ! -e "$WT" ] || fail "a child with a remote parent branch still created a worktree"
if git show-ref --verify --quiet "refs/heads/${CHILD}"; then fail "a child with a remote parent branch still created a branch"; fi

expect_ok env HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh 45 SLUG=explicit-main
[ "$(git -C "${R}/.worktrees/issue-45" rev-parse HEAD)" = "$(git rev-parse main)" ] \
  || fail "an explicit main choice did not start from main"

printf '{"parent":{"number":1,"state":"CLOSED"}}\n' >"$GH_PARENT_JSON"
expect_ok ./scripts/start-issue.sh 47 SLUG=closed-parent
[ "$(git -C "${R}/.worktrees/issue-47" rev-parse HEAD)" = "$(git rev-parse main)" ] \
  || fail "a closed parent changed the default base"

touch "$GH_PARENT_ERROR"
expect_refusal "Cannot determine whether issue 46 has an open parent" \
  ./scripts/start-issue.sh 46 SLUG=github-unavailable
[ ! -e "${R}/.worktrees/issue-46" ] || fail "a GitHub parent lookup failure created a worktree"
if git show-ref --verify --quiet refs/heads/feature/issue-46-github-unavailable; then
  fail "a GitHub parent lookup failure created a branch"
fi
rm "$GH_PARENT_ERROR"

printf '{"parent":null}\n' >"$GH_PARENT_JSON"
expect_ok env HARNESS_BASE_BRANCH="$PARENT" ./scripts/start-issue.sh 42 SLUG=child
[ "$(git -C "$WT" rev-parse HEAD)" = "$(git --git-dir="$ORIGIN" rev-parse "$PARENT")" ] \
  || fail "child does not start at the current parent branch"
[ "$(git config "branch.${CHILD}.gh-merge-base")" = "$PARENT" ] || fail "parent branch is not recorded"

expect_ok ./scripts/start-issue.sh 42 SLUG=child
expect_ok env HARNESS_BASE_BRANCH="$PARENT" ./scripts/start-issue.sh 42 SLUG=child
expect_refusal "already uses ${PARENT}" env HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh 42 SLUG=child
# The issue title may have changed; the branch in the worktree decides.
expect_ok env HARNESS_BASE_BRANCH="$PARENT" ./scripts/start-issue.sh 42
expect_refusal "already uses ${PARENT}" env HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh 42
[ "$(git config "branch.${CHILD}.gh-merge-base")" = "$PARENT" ] || fail "a refused restart changed the record"

expect_ok ./scripts/start-issue.sh 43 SLUG=plain
if git config "branch.feature/issue-43-plain.gh-merge-base" >/dev/null; then fail "an ordinary issue records a parent"; fi
expect_refusal "already uses main" env HARNESS_BASE_BRANCH="$PARENT" ./scripts/start-issue.sh 43 SLUG=plain

# --- Prepare, review, check and publish; a leftover variable has no effect --------
export HARNESS_BASE_BRANCH=main
cd "$WT"
printf 'child work\n' >child.txt
git commit -qam 'child work'
advance "$PARENT" parent.txt 'second child merged'
printf '%s\n' '{"features":[{"id":"a","title":"A","steps":[],"passes":true,"verification":"done"}]}' \
  >.copilot-tracking/issues/issue-42/feature_list.json
expect_ok ./scripts/create-pr.sh --prepare
[ "$(git merge-base HEAD "origin/${PARENT}")" = "$(git --git-dir="$ORIGIN" rev-parse "$PARENT")" ] \
  || fail "prepare did not use the latest parent branch"
[ "$(cat main.txt)" = seed ] || fail "prepare brought in main"

record_verdict() {
  printf '{"schema_version":1,"timestamp":"2026-08-08T00:00:00Z","span":"agent","harness.issue":42,"harness.version":"0.0.0-test","span_id":"e2e000000000000%s","gen_ai.operation.name":"invoke_agent","gen_ai.agent.name":"conductor","harness.lifecycle_step":"review_verdict","harness.feature_id":"a","harness.outcome":"pass","harness.review_mode":"full","harness.reviewed_sha":"%s"}\n' \
    "$1" "$(git rev-parse HEAD)" >>"${R}/.copilot-tracking/issues/issue-42/trace.jsonl"
}
record_verdict 1
expect_ok ./scripts/validation/review-gate.sh approve
reviewed="$(git rev-parse HEAD)"
advance "$PARENT" parent.txt 'third child merged'
expect_ok ./scripts/create-pr.sh --prepare
[ "$(git rev-parse HEAD)" != "$reviewed" ] || fail "fixture did not move the child"
expect_ok ./scripts/validation/review-gate.sh check

expect_ok ./scripts/run-sensors.sh --gate pre-pr
grep -Fq 'test_child_area.sh' "${TMP_DIR}/out" || fail "the child's own check was not selected"
if grep -Eq 'test_(main|parent)_area.sh' "${TMP_DIR}/out"; then fail "checks were selected against another base"; fi

expect_ok ./scripts/create-pr.sh --title t --body b --base main
[ "$(tail -n 2 "$GH_CREATED" | paste -sd' ' -)" = "--base ${PARENT}" ] \
  || fail "the pull request does not target the parent branch"

# --- Merge and clean up -----------------------------------------------------------
head="$(git rev-parse HEAD)"
merge="$(git commit-tree "HEAD^{tree}" -p "origin/${PARENT}" -m 'squashed child')"
git push -q origin "${merge}:refs/heads/${PARENT}"
write_record() { # <base>
  jq -n --arg head "$head" --arg merge "$merge" --arg base "$1" --arg branch "$CHILD" \
    '{headRefName:$branch,headRefOid:$head,baseRefName:$base,headRepository:{nameWithOwner:"example/test"},
      isCrossRepository:false,state:"MERGED",mergedAt:"2026-01-01T00:00:00Z",number:123,mergeCommit:{oid:$merge}}' >"$GH_RECORD"
}
# The approval covers the change against the parent, so no other target may merge.
write_record main
expect_refusal "targets main, not ${PARENT}" ./scripts/create-pr.sh
expect_refusal "targets main, not ${PARENT}" ./scripts/merge-pr.sh --squash --delete-branch
write_record "$PARENT"
expect_ok ./scripts/create-pr.sh
expect_ok ./scripts/merge-pr.sh --squash
cd "$R"
finish() { env FORCE=1 DELETE_BRANCH=1 ./scripts/finish-issue.sh 42 SLUG=child; }
# With the remote branch gone, only the merge record can justify the deletion.
git push -q origin ":refs/heads/${CHILD}"
write_record main
expect_refusal "PR base does not match intended base ${PARENT}" finish
git show-ref --verify --quiet "refs/heads/${CHILD}" || fail "a wrong target deleted the branch"
write_record "$PARENT"
# Git's own deletion also drops the recorded parent, which a retry still needs.
git push -q origin "$CHILD"
expect_ok finish
if git show-ref --verify --quiet "refs/heads/${CHILD}"; then fail "the merged child branch was kept"; fi
expect_ok finish

# A reopened issue starts fresh instead of inheriting the old parent.
expect_ok ./scripts/start-issue.sh 42 SLUG=child
[ "$(git -C "$WT" rev-parse HEAD)" = "$(git rev-parse main)" ] || fail "a new branch inherited an old parent"

printf 'PASS: child issues use their parent branch\n'
