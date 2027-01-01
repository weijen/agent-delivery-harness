#!/usr/bin/env bash
# start-issue.sh — begin work on a GitHub issue in an isolated git worktree.
#
# Usage:
#   ./scripts/start-issue.sh 1
#   ./scripts/start-issue.sh ISSUE=1
#   ./scripts/start-issue.sh ISSUE=1 SLUG=custom-slug
#
# Flow (the harness start-of-session ritual, mechanised):
#   1. Run ./scripts/init.sh; ABORT if the environment is not green. A worktree is only
#      created on top of a healthy environment. (Set SKIP_INIT=1 to bypass — for
#      scripted tests only; it defeats the purpose otherwise.)
#   2. Derive a slug from the issue title (gh) → branch feature/issue-NN-<slug>.
#   3. Create a worktree at <repo>/.worktrees/issue-NN on that branch (off main,
#      or off the parent branch in HARNESS_BASE_BRANCH for a child issue).
#   4. Scaffold .copilot-tracking/issues/issue-NN/ (feature_list.json, progress.md)
#      if missing.
#   5. Print the cd path + next steps. Idempotent: never clobbers an existing
#      worktree or branch.
#
# Exit codes: 0 ready · 1 usage / precondition failure

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${SCRIPT_DIR}/.."
# shellcheck source=scripts/lib/lifecycle-runtime-lib.sh
source "${SCRIPT_DIR}/lib/lifecycle-runtime-lib.sh"
# shellcheck source=scripts/lib/issue-lib.sh
source "${SCRIPT_DIR}/lib/issue-lib.sh"

lifecycle_runtime_trace_init start-issue

# Emit a JSON-quoted string literal for arbitrary input (including titles that
# carry double-quotes, backslashes, or newlines), so the scaffolded
# feature_list.json is always valid JSON. Prefers jq; falls back to a
# hand-rolled escaper when jq is unavailable.
json_string() {
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "$1" | jq -Rs .
    return
  fi
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\t'/\\t}"
  printf '"%s"' "$s"
}

require_explicit_base_for_open_parent() {
  local issue_num="$1" parent_info="" parent_number="" parent_state=""
  local parent_issue_pad="" remote_parent_refs="" parent_branch=""
  local remote_entry=""

  [ -n "${HARNESS_BASE_BRANCH:-}" ] && return 0

  if ! parent_info="$(gh issue view "$issue_num" --json parent -q '
    if .parent == null then ""
    elif ((.parent.number | type) == "number") and
      (.parent.state == "OPEN" or .parent.state == "CLOSED") then
      "\(.parent.number)\t\(.parent.state)"
    else error("unexpected parent issue response")
    end
  ')"; then
    red "✗ Cannot determine whether issue ${issue_num} has an open parent; GitHub could not answer. No branch or worktree was created. Set HARNESS_BASE_BRANCH explicitly to the intended base, or use HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh ${issue_num} to choose main."
    return 1
  fi
  [ -n "$parent_info" ] || return 0

  IFS=$'\t' read -r parent_number parent_state <<<"$parent_info"
  if ! [[ "$parent_number" =~ ^[0-9]+$ ]] \
    || { [ "$parent_state" != "OPEN" ] && [ "$parent_state" != "CLOSED" ]; }; then
    red "✗ GitHub returned an invalid parent for issue ${issue_num}; refusing to guess its base."
    return 1
  fi
  [ "$parent_state" = "OPEN" ] || return 0

  printf -v parent_issue_pad '%02d' "$parent_number"
  if ! remote_parent_refs="$(git ls-remote --heads origin "refs/heads/feature/issue-${parent_issue_pad}-*")"; then
    red "✗ Cannot determine whether open parent issue #${parent_number} has a branch on origin; refusing to start issue ${issue_num}."
    return 1
  fi
  [ -n "$remote_parent_refs" ] || return 0

  if [[ "$remote_parent_refs" == *$'\n'* ]]; then
    red "✗ Multiple origin branches match open parent issue #${parent_number}; choose the intended base explicitly:"
    while IFS= read -r remote_entry; do
      [ -n "$remote_entry" ] || continue
      parent_branch="${remote_entry#*$'\t'}"
      parent_branch="${parent_branch#refs/heads/}"
      printf '  HARNESS_BASE_BRANCH=%s ./scripts/start-issue.sh %s\n' "$parent_branch" "$issue_num" >&2
    done <<<"$remote_parent_refs"
    printf '  HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh %s\n' "$issue_num" >&2
    return 1
  fi

  parent_branch="${remote_parent_refs#*$'\t'}"
  parent_branch="${parent_branch#refs/heads/}"
  red "✗ Issue ${issue_num} has open parent #${parent_number}, and its branch ${parent_branch} exists on origin. Use HARNESS_BASE_BRANCH=${parent_branch} ./scripts/start-issue.sh ${issue_num} to use the parent, or HARNESS_BASE_BRANCH=main ./scripts/start-issue.sh ${issue_num} to choose main explicitly."
  return 1
}

# Terminal worktree_create lifecycle span via the shared EXIT-trap helper
# (issue #213 P-1, trace_lifecycle_init): once armed at the worktree stage
# below, every exit path — success, reuse, or a failed `git worktree add` —
# emits exactly one worktree_create span with the real exit status and duration,
# without touching any exit site. Late-bound attrs (branch/worktree/base_ref and
# the reuse/scaffold flags) are gathered at exit time by trace__start_issue_attrs.
WORKTREE_REUSED=false
SCAFFOLDED=false
trace__start_issue_attrs() {
  printf 'harness.branch=%s\n' "${BRANCH:-}"
  printf 'harness.worktree=%s\n' "${WORKTREE_DIR:-}"
  printf 'harness.base_ref=%s\n' "${base_ref:-}"
  printf 'harness.worktree_reused=%s\n' "${WORKTREE_REUSED}"
  printf 'harness.scaffolded=%s\n' "${SCAFFOLDED}"
}
trace_lifecycle_init worktree_create trace__start_issue_attrs

# --- Parse args -------------------------------------------------------------
NUM_ARG="" SLUG_ARG=""
for arg in "$@"; do
  case "$arg" in
    SLUG=*) SLUG_ARG="${arg#SLUG=}" ;;
    *)      NUM_ARG="$arg" ;;
  esac
done
if [ -z "$NUM_ARG" ]; then
  red "usage: ./scripts/start-issue.sh <issue-number> [SLUG=custom-slug]"
  exit 1
fi
ISSUE_NUM="$(issue_parse_number "$NUM_ARG")"

# start-issue runs from the main checkout on branch main, so branch/worktree
# issue resolution cannot work — export the parsed number (plan D6).
export TRACE_ISSUE="$ISSUE_NUM"

# Refuse to run from inside a linked worktree — start-issue operates on main.
if [ "$(git rev-parse --git-dir)" != "$(git rev-parse --git-common-dir)" ]; then
  red "✗ run start-issue.sh from the main checkout, not from a worktree."
  exit 1
fi
ROOT="$(issue_repo_root)"
cd "$ROOT"
if declare -F harness_identity_activate >/dev/null 2>&1; then
  harness_identity_activate "$ROOT"
fi

# --- 1. Preflight (init.sh) -------------------------------------------------
TRACE_T0="$(trace_now_ms)"
if [ "${SKIP_INIT:-0}" = "1" ]; then
  bold "==> Skipping init.sh (SKIP_INIT=1)"
  trace_span lifecycle \
    "harness.lifecycle_step=preflight" \
    "harness.outcome=pass" \
    "harness.exit_status=0" \
    "harness.duration_ms=$(( $(trace_now_ms) - TRACE_T0 ))" \
    "harness.preflight_skipped=true"
else
  bold "==> Running preflight (./scripts/init.sh)"
  preflight_rc=0
  env -u HARNESS_BASE_BRANCH "${ROOT}/scripts/init.sh" || preflight_rc=$?
  if [ "$preflight_rc" -ne 0 ]; then
    trace_span lifecycle \
      "harness.lifecycle_step=preflight" \
      "harness.outcome=fail" \
      "harness.exit_status=${preflight_rc}" \
      "harness.duration_ms=$(( $(trace_now_ms) - TRACE_T0 ))"
    red "✗ Preflight failed — fix the environment before starting an issue."
    exit 1
  fi
  trace_span lifecycle \
    "harness.lifecycle_step=preflight" \
    "harness.outcome=pass" \
    "harness.exit_status=0" \
    "harness.duration_ms=$(( $(trace_now_ms) - TRACE_T0 ))"
fi

# --- 2. Resolve naming ------------------------------------------------------
ISSUE_TITLE_RAW="$(issue_read_title "$ISSUE_NUM")"
require_explicit_base_for_open_parent "$ISSUE_NUM" || exit 1
if [ -z "$SLUG_ARG" ]; then
  SLUG_ARG="$(issue_derive_slug "$ISSUE_NUM" "$ISSUE_TITLE_RAW")"
fi
if declare -F harness_identity_configure_git >/dev/null 2>&1; then
  harness_identity_configure_git "$ROOT"
fi
resolve_issue_env "$ISSUE_NUM" "$SLUG_ARG"
# An existing worktree decides its branch, even when the issue title has changed.
if [ -e "$WORKTREE_DIR" ]; then
  wt_branch="$(git -C "$WORKTREE_DIR" symbolic-ref --quiet --short HEAD || true)"
  [ -z "$wt_branch" ] || BRANCH="$wt_branch"
fi
bold "==> Issue ${ISSUE_NUM}"
echo "  branch:   ${BRANCH}"
echo "  worktree: ${WORKTREE_DIR}"

# --- 3. Create worktree + branch (non-destructive) --------------------------
trace_lifecycle_arm
# Closeout keeps the record of a deleted branch; a new branch starts without it.
if [ ! -e "$WORKTREE_DIR" ] && ! git show-ref --verify --quiet "refs/heads/${BRANCH}"; then
  git config --unset "branch.${BRANCH}.gh-merge-base" || true
fi
base_branch="$(harness_base_branch "$BRANCH")"
if [ -n "${HARNESS_BASE_BRANCH:-}" ] && [ "$HARNESS_BASE_BRANCH" != "$base_branch" ]; then
  if [ -e "$WORKTREE_DIR" ] || git config --get "branch.${BRANCH}.gh-merge-base" >/dev/null; then
    red "✗ ${BRANCH} already uses ${base_branch}; refusing to change it to ${HARNESS_BASE_BRANCH}." >&2
    exit 1
  fi
  base_branch="$HARNESS_BASE_BRANCH"
  if ! git check-ref-format --branch "$base_branch" >/dev/null 2>&1; then
    red "✗ Invalid parent branch: ${base_branch}" >&2
    exit 1
  fi
  if ! git fetch origin "+refs/heads/${base_branch}:refs/remotes/origin/${base_branch}"; then
    red "✗ Parent branch ${base_branch} is not on origin, or origin is unavailable." >&2
    exit 1
  fi
fi
if [ -e "$WORKTREE_DIR" ]; then
  WORKTREE_REUSED=true
  green "✓ Worktree already exists — reusing it (no changes made)."
  echo
  echo "  cd ${WORKTREE_DIR}"
  exit 0
fi

base_ref="$base_branch"
if git show-ref --verify --quiet "refs/remotes/origin/${base_branch}"; then
  base_ref="origin/${base_branch}"
fi

if git show-ref --verify --quiet "refs/heads/${BRANCH}"; then
  echo "  branch ${BRANCH} already exists — attaching worktree to it."
  git worktree add "$WORKTREE_DIR" "$BRANCH"
else
  git worktree add -b "$BRANCH" "$WORKTREE_DIR" "$base_ref"
fi
if [ "$base_branch" != main ]; then
  git config "branch.${BRANCH}.gh-merge-base" "$base_branch"
fi
green "✓ Worktree created at ${WORKTREE_DIR} (base: ${base_ref})"

# --- 4. Scaffold per-issue tracking (gitignored) ----------------------------
if [ ! -d "$TRACKING_DIR" ]; then
  SCAFFOLDED=true
  mkdir -p "$TRACKING_DIR"
  [ -n "$ISSUE_TITLE_RAW" ] || ISSUE_TITLE_RAW="issue ${ISSUE_NUM}"
  ISSUE_TITLE_JSON="$(json_string "$ISSUE_TITLE_RAW")"
  cat > "${TRACKING_DIR}/feature_list.json" <<JSON
{
  "issue": ${ISSUE_NUM},
  "title": ${ISSUE_TITLE_JSON},
  "branch": "${BRANCH}",
  "feature_schema": {
    "id": "string",
    "title": "string",
    "steps": [],
    "passes": "boolean: set on the item in features, not here",
    "regression_sensor": null,
    "e2e_sensor": null,
    "blocked_on": null,
    "verification": null,
    "type": "feature (default) | repair — review findings routed as items (#449)",
    "finding_fingerprint": "required non-empty on type:repair — the finding's fingerprint"
  },
  "features": []
}
JSON
  cat > "${TRACKING_DIR}/progress.md" <<MD
# Issue ${ISSUE_NUM} progress

Status: not started.

- Branch: \`${BRANCH}\`
- Worktree: \`${WORKTREE_DIR}\`

## Action Log

$(progress_scaffold_placeholder_bullet)

$(progress_scaffold_guidance)
MD
  green "✓ Scaffolded ${TRACKING_DIR#"$WORKTREE_DIR"/} (feature_list.json, progress.md)"
else
  green "✓ Tracking dir already present — left untouched."
fi

# --- 5. Next steps ----------------------------------------------------------
echo
bold "Ready. Start working in the worktree:"
echo "  cd ${WORKTREE_DIR}"
echo "  gh issue view ${ISSUE_NUM} --json title,body,comments   # single source of truth"
echo "  # choose the approach using docs/HARNESS.md; clarify material decisions, then author ${TRACKING_DIR#"$WORKTREE_DIR"/}/feature_list.json and pick one passes:false feature"
