#!/usr/bin/env bash
# check-feature-list.sh — minimal, reusable feature-list completion check.
#
# Validates a per-issue .copilot-tracking/issues/issue-NN/feature_list.json:
#   * the file exists, is valid JSON, and is a JSON object;
#   * each .features[] item has id, title, steps (array), and passes (boolean);
#   * any passes:true feature carries non-empty verification text;
#   * passes:true and a non-empty blocked_on are mutually exclusive (a
#     replanned/blocked feature cannot also be passing — Loop 3, issue #88).
#
# Completion reporting matches finish-issue.sh:
#   * default mode: incomplete (passes:false) features are a NON-BLOCKING warning;
#   * REQUIRE_FEATURES_COMPLETE=1: jq, a nonempty feature array and completed
#     required items are mandatory; unavailable validation cannot succeed.
#
# It is deliberately generic to the harness: it does not read project docs,
# devcontainer, CI, or sensor registries, and never executes anything from the
# feature list.
#
# Usage:
#   ./scripts/validation/check-feature-list.sh 31
#   ./scripts/validation/check-feature-list.sh ISSUE=31
#   ./scripts/validation/check-feature-list.sh 31 SLUG=custom-slug   # slug is irrelevant to
#                                                          # resolution but accepted
#
# Exit codes: 0 ok (or warning-only) · 1 usage / invalid / hard-fail

set -euo pipefail

red()    { printf '\033[31m%s\033[0m\n' "$*"; }
green()  { printf '\033[32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/issue-lib.sh
source "${SCRIPT_DIR}/lib/issue-lib.sh"

# --- Tracing (issue #94, plan D5) --------------------------------------------
# Guarded source: a missing trace-lib.sh must never break the check.
if [ -f "${SCRIPT_DIR}/lib/trace-lib.sh" ]; then
  # shellcheck source=scripts/lib/trace-lib.sh
  source "${SCRIPT_DIR}/lib/trace-lib.sh"
fi
if ! declare -F trace_span >/dev/null 2>&1; then
  TRACE_NOOP_WARNED=0
  trace_span() {
    if [ "${TRACE_NOOP_WARNED}" = "0" ]; then
      printf 'check-feature-list: warning: scripts/lib/trace-lib.sh not found — trace spans disabled\n' >&2
      TRACE_NOOP_WARNED=1
    fi
    return 0
  }
  trace_now_ms() { printf '%s000' "$(date +%s 2>/dev/null || printf '0')"; }
fi

# Exactly ONE tool span per invocation (plan D2: the lifecycle vocabulary is
# frozen — feature-list validation is a tool span, never a lifecycle span),
# emitted from a stage-tracked EXIT trap (plan D3) so every path — pass,
# warn-only, hard fail, structural fail — carries the real exit status and
# duration without touching any exit site.
TRACE_STAGE=""
TRACE_T0=0
incomplete_count=""
TRACE_WARNING=""
trace__check_exit() {
  local rc=$?
  if [ "$TRACE_STAGE" = "check" ]; then
    local outcome=pass
    if [ "$rc" -ne 0 ]; then
      outcome=fail
    fi
    local -a attrs=(
      "gen_ai.tool.name=check-feature-list"
      "harness.outcome=${outcome}"
      "harness.exit_status=${rc}"
      "harness.duration_ms=$(( $(trace_now_ms) - TRACE_T0 ))"
      "harness.require_complete=${REQUIRE_FEATURES_COMPLETE:-0}"
    )
    if [ -n "$incomplete_count" ]; then
      attrs+=("harness.incomplete_count=${incomplete_count}")
    fi
    if [ -n "$TRACE_WARNING" ]; then
      attrs+=("harness.warning=${TRACE_WARNING}")
    fi
    trace_span tool "${attrs[@]}"
  fi
  exit "$rc"
}
trap trace__check_exit EXIT

# --- Parse args -------------------------------------------------------------
NUM_ARG=""
for arg in "$@"; do
  case "$arg" in
    SLUG=*) ;;
    *)      NUM_ARG="$arg" ;;
  esac
done
if [ -z "$NUM_ARG" ]; then
  red "usage: ./scripts/validation/check-feature-list.sh <issue-number> [SLUG=custom-slug]"
  exit 1
fi
ISSUE_NUM="$(issue_parse_number "$NUM_ARG")"

# The issue number arrives as an argument — export it so trace-lib resolution
# works from any branch or CWD (plan D6), and enter the traced stage.
export TRACE_ISSUE="$ISSUE_NUM"
TRACE_T0="$(trace_now_ms)"
TRACE_STAGE="check"

if ! command -v jq >/dev/null 2>&1; then
  if [ "${REQUIRE_FEATURES_COMPLETE:-0}" = "1" ]; then
    red "✗ jq is required for strict feature-list completion validation; install jq and retry."
    exit 1
  fi
  # D8 (#94-review carry-over via #97): the jq-less skip is a pass-shaped
  # outcome with no validation behind it — the EXIT-trap span must say so.
  TRACE_WARNING="jq_skipped"
  yellow "  ! jq not installed — skipping feature-list check"
  exit 0
fi

feature_list="$(issue_feature_list_path "$ISSUE_NUM")"

if [ ! -f "$feature_list" ]; then
  red "✗ feature_list.json not found at ${feature_list}"
  exit 1
fi

# --- Structural validation --------------------------------------------------
if ! jq empty "$feature_list" >/dev/null 2>&1; then
  red "✗ ${feature_list} is not valid JSON"
  exit 1
fi

if [ "$(jq -r 'type' "$feature_list")" != "object" ]; then
  red "✗ ${feature_list} must be a JSON object"
  exit 1
fi

# .features must be an array when present; default to [] when absent.
features_type="$(jq -r 'if has("features") then (.features | type) else "array" end' "$feature_list")"
if [ "$features_type" != "array" ]; then
  red "✗ ${feature_list}: .features must be an array"
  exit 1
fi

if [ "${REQUIRE_FEATURES_COMPLETE:-0}" = "1" ] \
    && ! jq -e '(.features | length) > 0' "$feature_list" >/dev/null; then
  red "✗ ${feature_list}: .features must be a non-empty array for required completion."
  echo "  Derive the required work from the issue, then implement and verify it before marking items complete."
  exit 1
fi

# Per-feature field validation. jq emits one diagnostic line per problem; an
# empty result means every feature is well formed.
problems="$(jq -r '
  def nonempty_trimmed_string:
    (type == "string") and ((gsub("\\s";"") | length) > 0);
  .features // []
  | to_entries[]
  | .key as $i | .value as $f
  | [
      (if ($f | has("id"))    and (($f.id    | type) == "string") and (($f.id | length) > 0) then empty else "feature[\($i)]: missing or empty string field: id" end),
      (if ($f | has("title")) and (($f.title | type) == "string") and (($f.title | length) > 0) then empty else "feature[\($i)]: missing or empty string field: title" end),
      (if ($f | has("steps")) and (($f.steps | type) == "array") then empty else "feature[\($i)]: missing field or non-array: steps" end),
      (if ($f | has("passes")) and (($f.passes | type) == "boolean") then empty else "feature[\($i)]: missing field or non-boolean: passes" end),
      (if (($f.passes // false) == true) and (((($f.verification // "") | type) != "string") or ((($f.verification // "") | gsub("\\s";"") | length) == 0)) then "feature[\($i)]: passes:true requires non-empty verification text" else empty end),
      (if (($f.passes // false) == true) and (($f.blocked_on // "") | nonempty_trimmed_string) then "feature[\($i)]: blocked_on and passes:true are mutually exclusive — a replanned/blocked feature cannot also be passing (reset it to passes:false)" else empty end),
      (if ($f | has("type")) and ((($f.type // "") | IN("feature", "repair")) | not) then "feature[\($i)]: type must be exactly \"feature\" or \"repair\" (#449 — a typo silently demotes a repair item to a feature and the routing audit cannot see it)" else empty end),
      (if (($f.type // "feature") == "repair") and ((($f.finding_fingerprint // "") | nonempty_trimmed_string) | not) then "feature[\($i)]: type:repair requires a non-empty finding_fingerprint (#449 — the review finding this item repairs)" else empty end)
    ]
  | .[]
' "$feature_list")"

if [ -n "$problems" ]; then
  red "✗ ${feature_list} has invalid feature entries:"
  while IFS= read -r line; do
    [ -n "$line" ] && red "  - ${line}"
  done <<<"$problems"
  exit 1
fi

# --- Completion state -------------------------------------------------------
# Sizing counts only real features: type:repair items are review findings
# routed through the list (#449), not scope — a well-reviewed issue must not
# read as oversized because its findings were properly itemized.
feature_count="$(jq '[.features[]? | select((.type // "feature") != "repair")] | length' "$feature_list")"
if [ "$feature_count" -gt 10 ]; then
  yellow "  ! ${feature_count} features: stop before implementation and propose a split; the owner may retain one issue (warning only)."
elif [ "$feature_count" -gt 5 ]; then
  yellow "  ! ${feature_count} features: continue and record why this remains one reviewable issue (warning only)."
fi

incomplete_count="$(jq '[.features[]? | select(.passes != true)] | length' "$feature_list")"
if [ "$incomplete_count" -gt 0 ]; then
  if [ "${REQUIRE_FEATURES_COMPLETE:-0}" = "1" ]; then
    red "✗ ${incomplete_count} incomplete feature_list items remain."
    echo "  Complete and verify the required work, then mark only genuinely completed items passes:true and retry."
    exit 1
  fi
  TRACE_WARNING="incomplete_features"
  yellow "  ! ${incomplete_count} incomplete feature_list items remain (warning only)."
  echo "    → Set REQUIRE_FEATURES_COMPLETE=1 to make this a hard gate."
  exit 0
fi

green "✓ feature_list.json is valid and all features are complete (passes:true)."
