#!/usr/bin/env bash
# merge-pr.sh — verify the PR's CI checks concluded green, then merge.
#
# A green remote CI run is a HARD precondition for merge. This script is the one
# place that enforces it: it resolves the PR for the current branch, confirms its
# required checks have concluded successfully, and only then merges. It is
# conductor-invoked — this is NOT GitHub auto-merge, and it never disables a
# required check or merges past a red/pending run.
#
# Usage:
#   ./scripts/merge-pr.sh -h|--help       # print this usage and exit 0 —
#                                          # side-effect free: no gh call, no merge
#   ./scripts/merge-pr.sh                 # gate, then `gh pr merge` with no flags
#   ./scripts/merge-pr.sh --squash --delete-branch   # extra FLAGS pass through to gh pr merge
#
# It takes NO PR number: the PR is resolved from the current worktree branch, so
# a positional arg (e.g. a bare PR number) is rejected to avoid merging the wrong PR.
#
# Steps:
#   1. Resolve the PR for the current branch (refuse if none is open).
#   2. Run `gh pr checks` — refuse the merge unless every check concluded green.
#   3. `gh pr merge` (passing through any extra args EXCEPT --delete-branch/-d).
#   4. If deletion was requested, clean up the branch worktree-safely.
#
# Branch deletion is worktree-safe and decoupled (issue #167): `--delete-branch`
# is NOT forwarded to `gh pr merge`, because gh would try to switch the current
# worktree back to `main` to delete the merged local branch — which fails with
# `'main' is already used by worktree` when the primary worktree owns `main`,
# leaving cleanup for the human. Instead the REMOTE merge runs alone (so its
# success is never coupled to local cleanup), and only after it succeeds does a
# warn-only block delete the verified local branch and then the remote branch — detaching
# HEAD in the current worktree first so no `main` checkout is ever attempted. A
# cleanup failure warns with a follow-up command; it never fails the merge.
#
# Exit codes: 0 merged · 3 structural-CI handback (#450 G2: the same check is
# red at >= 2 distinct tested commits — human ruling owed) · 1 no PR / checks
# are not green / merge failure / merge
#             not confirmed MERGED by GitHub after `gh pr merge` returned 0. A
#             post-merge cleanup failure warns but keeps exit 0 (the merge won).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/lifecycle-runtime-lib.sh
source "${SCRIPT_DIR}/lib/lifecycle-runtime-lib.sh"

# --- Help guard (issue #328) --------------------------------------------------
# -h/--help must exit 0 before ANY side effect (PR resolution, `gh pr checks`,
# `gh pr merge`, branch cleanup, or trace span emission) — scanned across all
# of $@, and placed before tracing is initialized below so no pr_merge span is
# ever armed for a
# help request.
for arg in "$@"; do
  case "$arg" in
    -h|--help)
      cat <<'EOF'
Usage: ./scripts/merge-pr.sh [FLAGS...]

Verify the current branch's open PR has green CI checks, then merge it. Takes
NO PR number — the PR is resolved from the current worktree branch. Any
merge method and commit-message options are forwarded to `gh pr merge`.
The wrapper owns the target repository, candidate SHA and branch cleanup.

Examples:
  ./scripts/merge-pr.sh
  ./scripts/merge-pr.sh --squash --delete-branch
EOF
      exit 0
      ;;
  esac
done

if [ -f "${SCRIPT_DIR}/lib/github-identity-lib.sh" ]; then
  # shellcheck source=scripts/lib/github-identity-lib.sh
  source "${SCRIPT_DIR}/lib/github-identity-lib.sh"
  harness_identity_activate "$(harness_identity_repo_root)"
fi

lifecycle_runtime_trace_init merge-pr

# Exactly ONE pr_merge lifecycle terminal span per invocation via the shared
# EXIT-trap helper (issue #213 P-1, trace_lifecycle_init). TRACE_STAGE names the
# last stage reached (resolve_pr|ci_checks|merge|done), surfaced as harness.stage
# by the attr callback; the trap is armed only once the stray-positional-arg
# refusal has passed, so that usage refusal emits nothing.
TRACE_STAGE=""
pr_number=""
merge_sha=""
merge_state=""
trace__merge_pr_attrs() {
  printf 'harness.stage=%s\n' "${TRACE_STAGE}"
  [ -n "$pr_number" ] && printf 'harness.pr_number=%s\n' "${pr_number}"
  [ -n "$merge_sha" ] && printf 'harness.merge_sha=%s\n' "${merge_sha}"
  [ -n "$merge_state" ] && printf 'harness.merge_state=%s\n' "${merge_state}"
}
trace_lifecycle_init pr_merge trace__merge_pr_attrs

# --- 0. Reject stray positional args ----------------------------------------
# This script resolves the target PR from the CURRENT worktree branch (below),
# so a non-flag positional arg — e.g. a bare PR number like `73` — never selects
# a PR; it would only leak through to `gh pr merge`. Refuse it before any merge
# so a mistaken arg cannot contribute to merging the wrong PR. Only pass-through
# flags (starting with `-`) are allowed.
for arg in "$@"; do
  case "$arg" in
    -*) : ;;  # a flag — forwarded to gh pr merge
    *)
      red "✗ Refusing to run: unexpected positional argument '${arg}'."
      echo "  merge-pr.sh merges the PR for the CURRENT worktree branch; it does not take a PR number."
      echo "  cd into the target issue's worktree and pass only flags, e.g.:"
      echo "    ./scripts/merge-pr.sh --squash --delete-branch"
      exit 1
      ;;
  esac
done

# --- 0b. Split off branch-deletion from the gh pass-through (issue #167) -----
# `--delete-branch`/`-d` is NOT forwarded to `gh pr merge`: gh would try to
# switch the current worktree back to `main` to delete the merged local branch,
# which fails when the primary worktree owns `main`. We keep every OTHER flag as
# the gh pass-through and perform the deletion ourselves, worktree-safely, only
# after the remote merge has succeeded (§4).
DELETE_BRANCH_REQUESTED=0
MERGE_FLAGS=()
requested_head=''
for arg in "$@"; do
  case "$arg" in
    --delete-branch | --delete-branch=* | -d) DELETE_BRANCH_REQUESTED=1 ;;
    --match-head-commit=*) requested_head="${arg#*=}" ;;
    --squash|-s|--merge|-m|--rebase|-r|--subject=*|--body=*|--body-file=*|--author-email=*) MERGE_FLAGS+=("$arg") ;;
    *) red "Unsupported merge option: $arg"; exit 1 ;;
  esac
done

# --- 1. Resolve the PR ------------------------------------------------------
TRACE_STAGE="resolve_pr"
trace_lifecycle_arm
pr_number="$(gh pr view --json number -q .number 2>/dev/null || true)"
if ! [[ "$pr_number" =~ ^[1-9][0-9]*$ ]]; then
  red "✗ No open PR found for this branch. Open one first: ./scripts/create-pr.sh --title \"…\""
  exit 1
fi
snapshot="$(gh api "repos/{owner}/{repo}/pulls/$pr_number")"
head_sha="$(jq -er --argjson pr "$pr_number" '
  select(.number == $pr and .state == "open") | .head.sha | select(test("^[a-f0-9]{40}$"))
' <<<"$snapshot")" || { red "Missing open PR candidate SHA"; exit 1; }
if [ -n "$requested_head" ] && [ "$requested_head" != "$head_sha" ]; then
  red "Requested head does not match PR candidate"; exit 1
fi
# Review and evidence cover a child issue only against its parent branch.
base_branch="$(harness_base_branch)"
if [ "$base_branch" != main ]; then
  pr_base="$(jq -r '.base.ref' <<<"$snapshot")"
  if [ "$pr_base" != "$base_branch" ]; then
    red "✗ PR #${pr_number} targets ${pr_base}, not ${base_branch}."
    echo "  Correct it with: gh pr edit ${pr_number} --base ${base_branch}"
    exit 1
  fi
fi

# --- 2. Gate on green CI ----------------------------------------------------
TRACE_STAGE="ci_checks"
bold "==> Verifying CI checks for PR #${pr_number}"
# A fine-grained key cannot list the checks of a private repository. It can read
# GitHub's overall result, which covers every check, and the jobs of this
# repository. Print both in the form of `gh pr checks --json name,state,link`.
restricted_checks() {
  local overall runs id jobs checks
  # GraphQL, not Bash, binds the query variables.
  # shellcheck disable=SC2016
  overall="$(gh api graphql -F 'owner={owner}' -F 'repo={repo}' -F pr="$pr_number" \
    -f query='query($owner:String!,$repo:String!,$pr:Int!){repository(owner:$owner,name:$repo){
      pullRequest(number:$pr){headRefOid statusCheckRollup{state}}}}')" || return 1
  checks="$(jq -ec --arg sha "$head_sha" '.data.repository.pullRequest | select(.headRefOid == $sha)
    | [{name:"All checks", state:(.statusCheckRollup.state // "MISSING"), link:""}]' <<<"$overall")" || return 1
  runs="$(gh api "repos/{owner}/{repo}/actions/runs?head_sha=${head_sha}&event=pull_request&per_page=100")" || return 1
  for id in $(jq -r '.workflow_runs | group_by(.workflow_id)[] | max_by(.run_number) | .id' <<<"$runs"); do
    jobs="$(gh api "repos/{owner}/{repo}/actions/runs/${id}/jobs?per_page=100")" || return 1
    checks="$(jq -c --argjson checks "$checks" '$checks + [.jobs[] | {name, link:.html_url,
      state:(if .status == "completed" then (.conclusion | ascii_upcase) else "PENDING" end)}]' <<<"$jobs")" || return 1
  done
  printf '%s\n' "$checks"
}
list_checks() {
  if [ "$restricted_key" -eq 1 ]; then restricted_checks; else gh pr checks "$pr_number" --json name,state,link; fi
}
restricted_key=0
checks_out="$(gh pr checks "$pr_number" 2>&1)" && checks_rc=0 || checks_rc=$?
if [ "$checks_rc" -ne 0 ] && [[ "$checks_out" == *"Resource not accessible by personal access token"* ]]; then
  restricted_key=1
  checks_out="$(restricted_checks)" || { red "✗ Refusing to merge PR #${pr_number}: this key cannot read the check results."; exit 1; }
  # "All checks" is not one check, so it must not count as "fail" for G2 below.
  checks_out="$(jq -r '.[] | [.name, (if .state == "SUCCESS" then "pass"
      elif .state == "SKIPPED" or .state == "NEUTRAL" then "skipping"
      elif .state == "PENDING" or .state == "EXPECTED" or .state == "MISSING" then "pending"
      elif .link == "" then "not green" else "fail" end), .link] | @tsv' <<<"$checks_out")"
  checks_rc=0
  if cut -f2 <<<"$checks_out" | grep -Eqv '^(pass|skipping)$'; then checks_rc=1; fi
fi
if [ "$checks_rc" -ne 0 ]; then
  printf '%s\n' "$checks_out"
  red "✗ Refusing to merge PR #${pr_number}: required CI checks are not green (still pending or failing)."
  echo "  Wait for the harness CI run to conclude green, then re-run ./scripts/merge-pr.sh."
  # G2 structural-red (issue #450): record each FAILING check against the
  # current head, then look for any check red at >= 2 DISTINCT commits — two
  # different code states failing the same check means the defect is likely
  # NOT in this branch (base-branch workflow, environment, or a
  # pull_request_target-style self-test blind spot; the #298 class-closure
  # principle applied to CI). Two adopter runs burned hours repairing
  # exactly this shape. Pending-only refusals record nothing.
  guardrail_dir="$(guardrail_state_dir 2>/dev/null || true)"
  if [ -n "$guardrail_dir" ]; then
    mkdir -p "$guardrail_dir"
    # Record the head GitHub actually TESTED (the remote PR head), never the
    # local HEAD: an unpushed local fix commit would otherwise fabricate a
    # second "distinct sha" from a CI run that never judged it (reviewer F2).
    tested_sha="$(gh pr view "$pr_number" --json headRefOid -q .headRefOid 2>/dev/null || true)"
    [ -n "$tested_sha" ] || tested_sha="$(git rev-parse HEAD 2>/dev/null || printf 'unknown')"
    printf '%s\n' "$checks_out" \
      | awk -F'\t' -v sha="$tested_sha" 'tolower($2) == "fail" {print sha "\t" $1}' \
      >> "${guardrail_dir}/ci-red-history.tsv" || true
    structural_checks="$(sort -u "${guardrail_dir}/ci-red-history.tsv" 2>/dev/null \
      | awk -F'\t' '{c[$2]++} END {for (k in c) if (c[k] >= 2) print k}')"
    if [ -n "$structural_checks" ]; then
      if [ "${RELEASE_STRUCTURAL_CI:-0}" = "1" ]; then
        yellow "⚠ structural-CI suspicion released by RELEASE_STRUCTURAL_CI=1 (human ruling, logged) — retiring the ruled-on history."
        # Retire the ruled-on rows: without this every later red would
        # re-escalate on the old evidence and normalize passing the release
        # flag on every run (reviewer F6).
        rm -f "${guardrail_dir}/ci-red-history.tsv" 2>/dev/null || true
        trace_span tool \
          "gen_ai.tool.name=merge-pr.structural-ci-release" \
          "harness.outcome=pass"
      else
        red "✗ structural CI failure suspected (#450 G2): the same check is red at >= 2 distinct tested commits:"
        while IFS= read -r sc; do
          [ -n "$sc" ] && echo "    - ${sc}"
        done <<< "$structural_checks"
        echo "  Two hypotheses — a human should judge which:"
        echo "    (a) the repair attempts are not converging (in-branch defect, common case);"
        echo "    (b) the defect is outside this branch: base workflows, runner environment,"
        echo "        or a pull_request_target-style self-test blind spot."
        echo "  Either way, more automated rounds are the wrong spend. Hand back to a human;"
        echo "  after the ruling, re-run with RELEASE_STRUCTURAL_CI=1."
        exit 3
      fi
    fi
  fi
  exit 1
fi
# A zero exit with no reported checks is NOT green — `gh pr checks` exits 0 when a
# PR has no check runs at all (e.g. the workflow never registered). Refuse so the
# gate cannot be bypassed by an absent CI run.
if [ -z "${checks_out//[[:space:]]/}" ]; then
  red "✗ Refusing to merge PR #${pr_number}: no CI checks were reported, so the checks are not green."
  echo "  Ensure the harness CI workflow ran on this PR before merging."
  exit 1
fi
# Use the current PR check as a locator, not as the authority for success.
# Look up numeric IDs only through this repository's Actions API.
require_actions_job() {
  local workflow="$1" job="$2" link run_id job_id run details
  link="$(jq -er --arg job "$job" '
    [.[] | select(.name == $job)] | select(length == 1) | .[0] | select(.state == "SUCCESS") | .link
  ' <<<"$current_checks")" || return 1
  [[ "$link" =~ /actions/runs/([1-9][0-9]*)/job/([1-9][0-9]*)$ ]] || return 1
  run_id="${BASH_REMATCH[1]}"; job_id="${BASH_REMATCH[2]}"
  run="$(gh api "repos/{owner}/{repo}/actions/runs/$run_id")" || return 1
  details="$(gh api "repos/{owner}/{repo}/actions/jobs/$job_id")" || return 1
  jq -en --argjson run "$run" --argjson job "$details" --argjson pr "$snapshot" \
    --arg path ".github/workflows/$workflow" --arg name "$job" --argjson rid "$run_id" --argjson jid "$job_id" '
    $run.id == $rid and $job.id == $jid and $job.run_id == $rid and
    ($run.run_attempt | type == "number" and . >= 1) and $run.run_attempt == $job.run_attempt and
    $run.path == $path and $run.event == "pull_request" and $job.name == $name and
    ([$run,$job] | all(.status == "completed" and .conclusion == "success")) and
    ($run.head_sha | test("^[a-f0-9]{40}$")) and $run.head_sha == $job.head_sha and
    ($run.head_sha == $pr.head.sha or $run.head_sha == $pr.merge_commit_sha) and
    ($run.pull_requests | type == "array") and
    ($run.pull_requests == [] or any($run.pull_requests[]; .number == $pr.number and .head.sha == $pr.head.sha))
  ' >/dev/null || return 1
  if jq -e '.pull_requests == []' <<<"$run" >/dev/null; then
    # GitHub can omit run membership. A URL alone could be copied: require
    # the actual CheckRun and its suite's WorkflowRun on this PR's rollup.
    # GraphQL, not Bash, binds the query variables.
    # shellcheck disable=SC2016
    gh api graphql --paginate --slurp -F 'owner={owner}' -F 'repo={repo}' -F pr="$pr_number" \
      -f query='query($owner:String!,$repo:String!,$pr:Int!,$endCursor:String){
        repository(owner:$owner,name:$repo){pullRequest(number:$pr){headRefOid statusCheckRollup{
          contexts(first:100,after:$endCursor){nodes{... on CheckRun{databaseId checkSuite{workflowRun{databaseId}}}}
            pageInfo{hasNextPage endCursor}}}}}}' |
      jq -e --arg sha "$head_sha" --argjson rid "$run_id" --argjson jid "$job_id" '
        length > 0 and all(.[]; .errors == null and .data.repository.pullRequest.headRefOid == $sha) and
        any(.[].data.repository.pullRequest.statusCheckRollup.contexts.nodes[];
          .databaseId == $jid and .checkSuite.workflowRun.databaseId == $rid)
      ' >/dev/null || return 1
  fi
}
current_checks="$(list_checks)"
if ! jq -e 'type == "array" and length > 0 and all(.[];
    .state == "SUCCESS" or .state == "NEUTRAL" or .state == "SKIPPED")' \
    <<<"$current_checks" >/dev/null; then
  red "Refusing merge: candidate check rollup is missing, malformed, or not green."
  exit 1
fi
if ! require_actions_job harness-smoke.yml 'Harness smoke'; then
  red "Refusing merge: missing successful candidate-bound Harness smoke workflow/job for $head_sha."
  exit 1
fi
# Read declarations and detect surfaces in the committed candidate, even when
# invoked from a nested directory or a checkout with local-only changes.
candidate_jobs() (
  local root tmp
  root="$(git rev-parse --show-toplevel)" || return 1
  tmp="$(mktemp -d)" || return 1
  trap 'rm -rf "$tmp"' EXIT
  git clone --quiet --shared --no-checkout -- "$root" "$tmp/tree" || return 1
  cd "$tmp/tree" || return 1
  git -c core.hooksPath=/dev/null -c core.symlinks=false checkout --quiet --detach "$head_sha" || return 1
  # Use the installed detector, not executable scripts from the candidate snapshot.
  # shellcheck source=scripts/lib/ci-coverage-lib.sh
  source "$SCRIPT_DIR/lib/ci-coverage-lib.sh" || return 1
  ci_required_jobs
)
if ! project_jobs="$(candidate_jobs)"; then
  red "Refusing merge: cannot determine required project jobs at $head_sha."
  exit 1
fi
while IFS=$'\t' read -r workflow job; do
  [ -n "$workflow" ] || continue
  if [ "$workflow" = harness-smoke.yml ] && [ "$job" = 'Harness smoke' ]; then continue; fi
  if ! require_actions_job "$workflow" "$job"; then
    red "Refusing merge: no successful candidate-bound $workflow / $job at $head_sha."
    exit 1
  fi
done <<<"$project_jobs"
green "✓ CI checks are green for PR #${pr_number} at ${head_sha}"

# _green_freeze <reason> — G3 (issue #450): CI is verified green at this
# point, so ANY merge failure here is non-CI by construction (branch
# protection, required approval the agent cannot supply, a conflict). Every
# commit after green has only downside (one adopter run went green at
# 16:33, kept committing, and was red again by 17:02) — freeze further
# create-pr rounds until a human acts.
_green_freeze() {
  local reason="$1" sd
  sd="$(guardrail_state_dir 2>/dev/null || true)"
  red "✗ green-freeze (#450 G3): CI is green but the merge did not complete — ${reason}."
  echo "  This block is not fixable by more commits. Hand back to a human"
  echo "  (approve/merge manually, or resolve the conflict), then either merge"
  echo "  directly or release the freeze: RELEASE_GREEN_FREEZE=1 ./scripts/create-pr.sh"
  if [ -n "$sd" ]; then
    mkdir -p "$sd"
    {
      printf 'sha=%s\n' "$(git rev-parse HEAD 2>/dev/null || printf 'unknown')"
      printf 'pr=%s\n' "$pr_number"
      printf 'reason=%s\n' "$reason"
      printf 'date=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || printf 'unknown')"
    } > "${sd}/green-freeze"
    echo "  Freeze marker: ${sd}/green-freeze (cleared automatically on a successful merge)"
  fi
}

# --- 3. Merge ---------------------------------------------------------------
TRACE_STAGE="merge"
bold "==> Merging PR #${pr_number}"
merge_cmd_rc=0
gh pr merge "$pr_number" "--match-head-commit=$head_sha" ${MERGE_FLAGS[@]+"${MERGE_FLAGS[@]}"} || merge_cmd_rc=$?
if [ "$merge_cmd_rc" -ne 0 ]; then
  _green_freeze "gh pr merge exited ${merge_cmd_rc} with green checks"
  exit 1
fi

# --- 3b. Authoritative post-merge verification (issue #328) -----------------
# `gh pr merge` returning 0 is NOT sufficient evidence of a merge: re-query
# GitHub directly so success is reported (and the pr_merge span stamped with
# merge_sha/merge_state) only when GitHub itself confirms MERGED with a merge
# commit. A false-success here (e.g. a race, a stale merge, or a queued-but-
# not-yet-applied merge) must fail loudly instead of printing "merged.".
TRACE_STAGE="merge_verify"
bold "==> Verifying PR #${pr_number} is confirmed merged"
verify_out="$(gh pr view "$pr_number" --json state,mergeCommit \
  -q '(.state // "") + "\t" + (.mergeCommit.oid // "")' 2>/dev/null || true)"
merge_state="${verify_out%%$'\t'*}"
merge_sha="${verify_out#*$'\t'}"
if [ "$merge_state" != "MERGED" ] || [ -z "$merge_sha" ]; then
  red "✗ Refusing to report success: PR #${pr_number} is not confirmed MERGED (gh pr view reports state=${merge_state:-<empty>})."
  echo "  gh pr merge exited 0, but GitHub does not yet show a MERGED state with a merge commit."
  echo "  Re-run ./scripts/merge-pr.sh once confirmed, or check GitHub manually: gh pr view --web"
  exit 1
fi
TRACE_STAGE="done"
green "✓ PR #${pr_number} merged."
# Successful merge retires the #450 guardrail state: the round converged.
guardrail_dir="$(guardrail_state_dir 2>/dev/null || true)"
if [ -n "$guardrail_dir" ]; then
  rm -f "${guardrail_dir}/green-freeze" "${guardrail_dir}/ci-red-history.tsv" 2>/dev/null || true
fi

# --- 4. Worktree-safe, decoupled branch cleanup (issue #167) ----------------
# Reached ONLY after a successful merge, so remote-merge success is never masked
# by a local-cleanup failure. Each step warns (never `exit`s) and prints a
# follow-up command; a failure here keeps the overall exit at 0.
if [ "$DELETE_BRANCH_REQUESTED" = "1" ]; then
  if [ -f "${SCRIPT_DIR}/lib/finish-lib.sh" ]; then
    # shellcheck source=scripts/lib/finish-lib.sh
    source "${SCRIPT_DIR}/lib/finish-lib.sh"
  fi
  branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  if [ -z "$branch" ] || [ "$branch" = "HEAD" ]; then
    yellow "! Skipping branch cleanup: current worktree HEAD is not on a named branch."
  elif [ "$(git rev-parse HEAD)" != "$head_sha" ]; then
    yellow "! Branch head moved since review; preserving local and remote branch ${branch}."
  elif ! declare -F finish_delete_merged_branch >/dev/null 2>&1; then
    yellow "! Branch cleanup helper unavailable; preserving local and remote branch ${branch}."
  else
    bold "==> Cleaning up branch ${branch} (worktree-safe)"
    if git checkout --detach --quiet 2>/dev/null; then
      if finish_delete_merged_branch "$branch" "$head_sha" "$merge_sha"; then
        green "✓ Deleted local branch ${branch} (worktree now detached)"
        if push_err="$(git push "--force-with-lease=refs/heads/${branch}:${head_sha}" \
          origin ":refs/heads/${branch}" 2>&1)"; then
          green "✓ Deleted remote branch ${branch}"
        else
          yellow "! Remote branch ${branch} retained or already absent: ${push_err}"
          echo "  Inspect its current head before requesting any further cleanup."
        fi
      else
        yellow "! Local and remote branch ${branch} preserved: cleanup proof or Git safety checks failed."
        echo "  Inspect the diagnostic above; finish the issue from the main checkout."
      fi
    else
      yellow "! Could not detach HEAD to delete local branch ${branch} safely."
      echo "  From the main checkout use the verified finish-issue cleanup path."
    fi
  fi
fi
