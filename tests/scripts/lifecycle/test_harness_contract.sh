#!/usr/bin/env bash
# test_harness_contract.sh — validate the harness scripts against the frozen
# lifecycle contract in docs/harness-contract.yml.
#
# docs/harness-contract.yml is the machine-readable authority for the harness
# lifecycle. This sensor reads it (with a small awk YAML reader — no PyYAML
# dependency) and verifies that the current scripts still expose the declared
# behavior. It is intentionally conservative and shell-based:
#
#   1. Every contract-declared script exists, is executable, and parses (bash -n).
#   2. A hardcoded required-script backstop: the contract itself must still
#      declare all seven harness entrypoints (so deleting one from the YAML and
#      the script together does not silently shrink the contract).
#   3. Every declared lifecycle step, env flag, state transition, and failure
#      mode still appears (as its `present:` regex) in its owning script.
#   4. The language-neutral owner scripts contain none of the declared language /
#      toolchain tokens (issue naming, worktree lifecycle, feature-list schema,
#      review-gate state, and PR closeout must stay language-neutral).
#   5. Internal consistency: every `owner:` referenced is a declared script.
#
# The sensor FAILS if a required script, lifecycle obligation, Action Log
# scaffold, feature-list requirement, or review-gate boundary is removed from the
# scripts without an intentional update to the contract and this test.
#
# Exit codes: 0 contract honored · 1 a contract obligation regressed.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
CONTRACT="${ROOT}/docs/harness-contract.yml"

# shellcheck source=/dev/null
source "${ROOT}/tests/scripts/lib/tap.sh"

# This sensor already accumulates rather than fail-fast: fail() records a
# diagnostic and bumps a PER-SCENARIO counter WITHOUT aborting, and
# end_scenario() turns that counter into exactly one TAP row and resets it for
# the next scenario. HOW results are reported changes (accumulate -> per-scenario
# TAP); WHAT each section exercises is unchanged.
sec_fails=0
fail() {
  printf '# %s\n' "$*" >&2
  sec_fails=$((sec_fails + 1))
}
end_scenario() {
  if [ "$sec_fails" -eq 0 ]; then tap_ok "$1"; else tap_not_ok "$1"; fi
  sec_fails=0
}

[ -f "$CONTRACT" ] || { printf '# BLOCKING: contract not found at %s\n' "$CONTRACT" >&2; exit 1; }

if [ -e "${ROOT}/scripts/trace-report.sh" ]; then
  fail "retired trace-report.sh still exists"
fi
[ -x "${ROOT}/scripts/render-action-log.sh" ] \
  || fail "live Action Log renderer must remain executable"
for active_doc in \
  .github/instructions/harness.instructions.md \
  docs/HARNESS.md \
  docs/observability-and-trace-schema.md; do
  if grep -q 'trace-report\.sh' "${ROOT}/${active_doc}"; then
    fail "${active_doc} still advertises the retired trace reporter"
  fi
done
end_scenario "trace reporter retired while Action Log rendering remains live"

# --- awk YAML readers (tailored to docs/harness-contract.yml's flat shape) ----

# parse_records SECTION
#   Emit one line per list item under top-level SECTION. Fields are joined with a
#   TAB; each field is `key=value`. A bare scalar item `- value` emits `_=value`.
#   Splitting is on the FIRST ": " (colon+space) so regex values keeping a `:`
#   without a following space survive intact.
parse_records() {
  awk -v section="$1" '
    function trim(s){ gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function flush(){ if (have) { print rec; have=0; rec="" } }
    # top-level key (column 0, ends in ":")
    /^[A-Za-z_]+:/ {
      flush()
      k=$0; sub(/:.*/, "", k)
      insec=(k==section)
      next
    }
    !insec { next }
    /^  - / {
      flush()
      have=1
      body=$0; sub(/^  - /, "", body)
      if (body ~ /: /) {
        key=body; sub(/: .*/, "", key); key=trim(key)
        val=body; sub(/^[^:]*: /, "", val)
        rec=key "=" val
      } else if (body != "") {
        rec="_=" trim(body)
      }
      next
    }
    /^    [A-Za-z_]+:/ {
      if (!have) next
      line=trim($0)
      key=line; sub(/:.*/, "", key)
      val=line; sub(/^[^:]*:[ ]?/, "", val)
      rec=rec "\t" key "=" val
      next
    }
    END { flush() }
  ' "$CONTRACT"
}

# parse_nested_list SECTION SUBKEY
#   Emit the scalar items of a 4-space-indented `- value` list that lives under a
#   2-space `SUBKEY:` mapping inside top-level SECTION (used for language_neutral).
parse_nested_list() {
  awk -v section="$1" -v subkey="$2" '
    function trim(s){ gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    /^[A-Za-z_]+:/ { k=$0; sub(/:.*/, "", k); insec=(k==section); insub=0; next }
    !insec { next }
    /^  [A-Za-z_]+:/ { sk=trim($0); sub(/:.*/, "", sk); insub=(sk==subkey); next }
    insub && /^    - / { v=$0; sub(/^    - /, "", v); print trim(v) }
  ' "$CONTRACT"
}

# field RECORD KEY — extract value of KEY from a TAB-joined record line.
field() {
  printf '%s\n' "$1" | tr '\t' '\n' | awk -F= -v k="$2" '$1==k { sub(/^[^=]*=/, ""); print; exit }'
}

# require_contract_record SECTION KEY VALUE [OWNER|OWNER2]
#   Backstop a required contract entry even if deleting the YAML record would
#   otherwise make the generic section scan silently skip it.
require_contract_record() {
  local section="$1" key="$2" expected_value="$3" expected_owners="${4:-}"
  local rec actual_owner found
  found=0
  while IFS= read -r rec; do
    [ -n "$rec" ] || continue
    if [ "$(field "$rec" "$key")" = "$expected_value" ]; then
      found=1
      if [ -n "$expected_owners" ]; then
        actual_owner="$(field "$rec" owner)"
        case "|${expected_owners}|" in
          *"|${actual_owner}|"*) : ;;
          *) fail "${section}/${expected_value}: owner must be one of ${expected_owners}, got ${actual_owner:-<empty>}" ;;
        esac
      fi
    fi
  done < <(parse_records "$section")
  [ "$found" -eq 1 ] || fail "contract no longer declares ${section}/${expected_value}"
}

# --- 1. Declared scripts: exist, executable, parse ---------------------------
declared_scripts=""
while IFS= read -r rec; do
  [ -n "$rec" ] || continue
  p="$(field "$rec" path)"
  [ -n "$p" ] || continue
  declared_scripts="${declared_scripts} ${p}"
  abs="${ROOT}/${p}"
  if [ ! -f "$abs" ]; then
    fail "declared script missing: ${p}"
    continue
  fi
  [ -x "$abs" ] || fail "declared script not executable: ${p}"
  bash -n "$abs" 2>/dev/null || fail "declared script does not parse (bash -n): ${p}"
done < <(parse_records scripts)
end_scenario "declared scripts exist, are executable, and parse (bash -n)"

# --- 2. Required-script backstop (contract must not silently shrink) ---------
for required in \
  scripts/init.sh \
  scripts/lifecycle/init.sh \
  scripts/lib/github-identity-lib.sh \
  scripts/lib/issue-lib.sh \
  scripts/start-issue.sh \
  scripts/lifecycle/start-issue.sh \
  scripts/validation/check-feature-list.sh \
  scripts/validation/review-gate.sh \
  scripts/create-pr.sh \
  scripts/lifecycle/create-pr.sh \
  scripts/merge-pr.sh \
  scripts/lifecycle/merge-pr.sh \
  scripts/finish-issue.sh \
  scripts/lifecycle/finish-issue.sh \
  scripts/lib/trace-lib.sh; do
  case " ${declared_scripts} " in
    *" ${required} "*) : ;;
    *) fail "contract no longer declares required script: ${required}" ;;
  esac
done
end_scenario "contract still declares every required harness script"

# --- 2b. Four-gate structure and CI-green backstop ---------------------------
gate_sections=(gate_start gate_sensors gate_review gate_merge_closeout)
for section in "${gate_sections[@]}"; do
  records="$(parse_records "$section")"
  if [ -z "$records" ]; then
    fail "contract does not declare ${section}"
    continue
  fi
  while IFS= read -r rec; do
    [ -n "$rec" ] || continue
    for required_field in id trigger consumes produces mode owner present; do
      [ -n "$(field "$rec" "$required_field")" ] \
        || fail "${section}: record is missing ${required_field}"
    done
    mode="$(field "$rec" mode)"
    case "$mode" in
      hard|warn) ;;
      *) fail "${section}: mode must be hard or warn, got '${mode:-<empty>}'" ;;
    esac
  done <<< "$records"
done
require_contract_record gate_sensors id pre-pr-evidence scripts/lifecycle/create-pr.sh
require_contract_record gate_merge_closeout id ci-green-merge scripts/lifecycle/merge-pr.sh
if grep -q -- '--last' scripts/run-sensors.sh scripts/validation/run-sensors.sh; then
  fail "run-sensors.sh must not retain the retired unconsumed --last interface"
fi
if grep -Eq 'status_doc_gate|status-doc' scripts/validation/review-gate.sh; then
  fail "review-gate.sh must not retain the retired status-document gate surface"
fi
end_scenario "contract declares four complete gates with wired sensors and CI-green merge"

# --- 2c. Evidence provenance, SHA chains, and governed bypasses --------------
grep -Eq '^version:[[:space:]]+2$' "$CONTRACT" \
  || fail "contract version must be 2"
grep -Eq '^review_by:[[:space:]]+[0-9]{4}-[0-9]{2}-[0-9]{2}$' "$CONTRACT" \
  || fail "contract must declare a review_by date"
require_contract_record evidence id sensor-summary
require_contract_record evidence id progress-prose
require_contract_record policy id hard-gates-observed-only
require_contract_record policy id new-rules-warn-first
require_contract_record sha_bindings id approval-head scripts/validation/review-gate.sh
require_contract_record sha_bindings id review-verdict scripts/trace/log-handback.sh
require_contract_record sha_bindings id ci-green-head scripts/lifecycle/merge-pr.sh
require_contract_record bypasses id FORCE scripts/lifecycle/finish-issue.sh
require_contract_record bypasses id SKIP_CI_GATE scripts/validation/review-gate.sh
require_contract_record bypasses id CREATE_PR_NO_REWRITE scripts/lifecycle/create-pr.sh
while IFS= read -r rec; do
  [ -n "$rec" ] || continue
  provenance="$(field "$rec" provenance)"
  case "$provenance" in
    harness-observed|agent-claimed) ;;
    *) fail "evidence record has invalid provenance '${provenance:-<empty>}'" ;;
  esac
done < <(parse_records evidence)
while IFS= read -r rec; do
  [ -n "$rec" ] || continue
  [ -n "$(field "$rec" audit)" ] || fail "bypass record is missing audit obligation"
done < <(parse_records bypasses)
end_scenario "contract declares evidence governance, SHA bindings, and audited bypasses"

# --- 2d. Trace-lib registration backstop (issue #93) -------------------------
# scripts/lib/trace-lib.sh is the language-neutral tracing primitive sourced by the
# lifecycle scripts. The required-script backstop above forces the contract to
# keep declaring it in the scripts list (section 1 then enforces that it
# exists, is executable, and parses with bash -n), and section 4 asserts it
# stays inside the language-neutral boundary alongside the other owners.

# --- 2d. Trace-emission backstop (issue #94) ----------------------------------
# The lifecycle entrypoints emit schema-v1 spans via lifecycle-runtime-lib.sh,
# while check-feature-list.sh sources trace-lib.sh directly.
te_required=(
  scripts/lifecycle/start-issue.sh
  scripts/validation/check-feature-list.sh
  scripts/validation/review-gate.sh
  scripts/lifecycle/create-pr.sh
  scripts/lifecycle/merge-pr.sh
  scripts/lifecycle/finish-issue.sh
)
for owner in "${te_required[@]}"; do
  abs="${ROOT}/${owner}"
  if [ ! -f "$abs" ]; then
    fail "trace_emission/${owner}: instrumented script missing"
    continue
  fi
  if [ "$owner" = "scripts/validation/check-feature-list.sh" ]; then
    grep -Eq 'trace_span' "$abs" \
      || fail "trace_emission/${owner}: no trace_span reference — trace emission removed (issue #94)"
    grep -Eq 'trace-lib\.sh' "$abs" \
      || fail "trace_emission/${owner}: no trace-lib.sh sourcing reference (issue #94)"
  else
    grep -Eq 'lifecycle-runtime-lib\.sh' "$abs" \
      || fail "trace_emission/${owner}: no lifecycle runtime sourcing reference (issue #423)"
    grep -Eq 'lifecycle_runtime_trace_init' "$abs" \
      || fail "trace_emission/${owner}: shared trace bootstrap is not initialized (issue #423)"
  fi
done
end_scenario "lifecycle scripts retain schema-v1 trace instrumentation"

# --- 2e. Trace checker contract ------------------------------------------------
require_contract_record scripts path scripts/check-trace-consistency.sh
end_scenario "contract declares the trace consistency checker"

# --- 2f. Retired concepts stay out of the contract ---------------------------
for retired in feature_start teeth-proof conductor; do
  if grep -Eiq -- "$retired" "$CONTRACT"; then
    fail "contract still asserts retired '${retired}' semantics"
  fi
done
end_scenario "contract excludes retired feature-start, teeth-proof, and role-era claims"

# --- 3. Lifecycle / env flags / state transitions / failure modes ------------
# Each declared obligation must still appear (as its present: regex) in its owner.
check_owner_present() {
  local section="$1" rec id owner present abs kind
  while IFS= read -r rec; do
    [ -n "$rec" ] || continue
    id="$(field "$rec" id)"; [ -n "$id" ] || id="$(field "$rec" name)"
    owner="$(field "$rec" owner)"
    present="$(field "$rec" present)"
    if [ -z "$owner" ] || [ -z "$present" ]; then
      fail "${section}/${id:-?}: missing owner or present in contract"
      continue
    fi
    case " ${declared_scripts} " in
      *" ${owner} "*) : ;;
      *) fail "${section}/${id}: owner '${owner}' is not a declared script" ;;
    esac
    abs="${ROOT}/${owner}"
    [ -f "$abs" ] || { fail "${section}/${id}: owner file missing: ${owner}"; continue; }
    if ! grep -Eiq -- "$present" "$abs"; then
      fail "${section}/${id}: pattern '${present}' no longer found in ${owner}"
    fi
    kind="$(field "$rec" kind)"
    if [ -n "$kind" ] && [ "$kind" != "hard" ] && [ "$kind" != "warn" ]; then
      fail "${section}/${id}: kind must be 'hard' or 'warn', got '${kind}'"
    fi
  done < <(parse_records "$section")
}

for section in "${gate_sections[@]}"; do
  check_owner_present "$section"
done
end_scenario "four-gate obligations still present in their owner scripts"
check_owner_present env_flags
end_scenario "env-flag obligations still present in their owner scripts"
check_owner_present sha_bindings
end_scenario "SHA-binding obligations still present in their owner scripts"
check_owner_present bypasses
end_scenario "bypass obligations still present in their owner scripts"

# --- 4. Language-neutral boundary -------------------------------------------
neutral_owners="$(parse_nested_list language_neutral owners)"
neutral_tokens="$(parse_nested_list language_neutral tokens)"
[ -n "$neutral_owners" ] || fail "language_neutral.owners is empty in the contract"
[ -n "$neutral_tokens" ] || fail "language_neutral.tokens is empty in the contract"

# Trace-lib language-neutral backstop (issue #93): the tracing primitive must
# stay inside the language-neutral boundary so it never grows language
# branches; the owners loop below then applies the token guard to it.
grep -qx 'scripts/lib/trace-lib.sh' <<< "$(printf '%s\n' "$neutral_owners")" \
  || fail "language_neutral.owners no longer includes scripts/lib/trace-lib.sh (issue #93 tracing primitive)"

while IFS= read -r owner; do
  [ -n "$owner" ] || continue
  abs="${ROOT}/${owner}"
  if [ ! -f "$abs" ]; then
    fail "language_neutral owner missing: ${owner}"
    continue
  fi
  while IFS= read -r token; do
    [ -n "$token" ] || continue
    if grep -Eiqw -- "$token" "$abs"; then
      fail "language token '${token}' leaked into language-neutral script ${owner}"
    fi
  done <<< "$neutral_tokens"
done <<< "$neutral_owners"
end_scenario "language-neutral scripts contain no language/toolchain tokens"

# --- 5. No stale IMPLEMENTATION-STATUS references in tracked files -----------
# The repo-wide status doc is named docs/PROGRESS.md everywhere (issue #84). Any
# surviving IMPLEMENTATION-STATUS reference reintroduces the naming split.
stale_status_refs="$(git -C "$ROOT" grep -I -l "IMPLEMENTATION-STATUS" -- . ':!tests/scripts/lifecycle/test_harness_contract.sh' 2>/dev/null || true)"
if [ -n "$stale_status_refs" ]; then
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    fail "stale IMPLEMENTATION-STATUS reference in tracked file: ${f} (use docs/PROGRESS.md)"
  done <<< "$stale_status_refs"
fi
end_scenario "no stale IMPLEMENTATION-STATUS references in tracked files"

# --- 6. Doctrine: feature_start obligation + governed-waiver precedence -----
# harness.instructions.md must state, next to the handback-triple rule (the
# "Required per-feature handoff sequence" section through its adjacent
# "Teeth-proof evidence" subsection), that every passes:true feature requires
# Historical feature_start spans remain accepted, but the section must state
# that they are no longer required for passes:true features.
DOCTRINE="${ROOT}/.github/instructions/harness.instructions.md"
if [ -f "$DOCTRINE" ]; then
  handback_section="$(awk '
    /^#### Required per-feature handoff sequence/ { f=1 }
    /^#### Agent-span conventions/ { if (f) exit }
    f { print }
  ' "$DOCTRINE")"
  if [ -z "$handback_section" ]; then
    fail "harness.instructions.md: missing the 'Required per-feature handoff sequence' heading anchor (issue #291)"
  else
    for token in 'feature_start' 'passes:true' 'historical'; do
      grep -qi -- "$token" <<< "$(printf '%s' "$handback_section")" \
        || fail "harness.instructions.md handoff section must mention '${token}' for retirement tolerance"
    done
    grep -Eqi '(not|required no longer|no longer required)' <<< "$(printf '%s' "$handback_section")" \
      || fail "harness.instructions.md must state feature_start is not required"
  fi
else
  fail "missing ${DOCTRINE}"
fi
end_scenario "doctrine states feature_start retirement and historical tolerance"

# Sourceable libraries have a single canonical home, including linked worktrees.
libraries=(ci-coverage economics-report finish github-identity issue lifecycle-runtime reconcile trace)
for library in "${libraries[@]}"; do
  old="scripts/${library}-lib.sh"
  canonical="scripts/lib/${library}-lib.sh"
  [ -f "${ROOT}/${canonical}" ] || fail "canonical sourceable library missing: ${canonical}"
  [ ! -e "${ROOT}/${old}" ] || fail "flat duplicate library remains: ${old}"
  mapped="$(parse_records layout_moves | awk -F '\t' -v old="$old" '
    $1 == "from=" old { for (i=2; i<=NF; i++) if ($i ~ /^to=/) {sub(/^to=/, "", $i); print $i} }
  ')"
  [ "$mapped" = "$canonical" ] || fail "layout map must preserve identity: ${old} -> ${canonical}"
done
if [ "$sec_fails" -eq 0 ]; then
  layout_tmp="$(mktemp -d)"
  trap 'rm -rf "$layout_tmp"' EXIT
  layout_repo="${layout_tmp}/source"
  mkdir -p "${layout_repo}/scripts/lib" "${layout_repo}/scripts/validation" "${layout_repo}/profiles" "${layout_repo}/schemas"
  cp "${ROOT}/scripts/lib/"*.sh "${layout_repo}/scripts/lib/"
  cp "${ROOT}/profiles/"*.profile.sh "${layout_repo}/profiles/"
  cp "${ROOT}/schemas/trace-schema.v1.json" "${layout_repo}/schemas/"
  printf '9.8.7-layout\n' >"${layout_repo}/VERSION"
  git -C "$layout_repo" init -q -b main
  git -C "$layout_repo" config user.name "Harness Test"
  git -C "$layout_repo" config user.email "harness-test@example.invalid"
  git -C "$layout_repo" config commit.gpgsign false
  git -C "$layout_repo" add scripts profiles schemas VERSION
  git -C "$layout_repo" commit -qm "library layout fixture"
  git -C "$layout_repo" worktree add -q -b feature/issue-07-layout "${layout_tmp}/linked"
  layout_main="$(cd "$layout_repo" && pwd -P)"
  for checkout in "$layout_repo" "${layout_tmp}/linked"; do
    mkdir -p "${checkout}/unrelated/cwd"
    if ! (
      cd "${checkout}/unrelated/cwd" || exit 1
      for library in "${libraries[@]}"; do
        # shellcheck source=/dev/null
        source "${checkout}/scripts/lib/${library}-lib.sh" || exit 1
      done
      [ "$(harness_identity_repo_root)" = "$layout_main" ] &&
      [ "$(cd "$(issue_repo_root)" && pwd -P)" = "$layout_main" ] &&
      [ -f "${CI_COVERAGE_PROFILES_DIR}/python.profile.sh" ] &&
      declare -F reconcile_entry >/dev/null &&
      lifecycle_runtime_trace_init layout-fixture &&
      TRACE_ISSUE=7 trace_span lifecycle "harness.lifecycle_step=preflight" "harness.outcome=pass"
    ); then
      fail "sourceable library behavior failed from nested cwd: ${checkout}"
    fi
  done
  jq -se 'length == 2 and all(.[]; .["harness.version"] == "9.8.7-layout")' \
    "${layout_main}/.copilot-tracking/issues/issue-07/trace.jsonl" >/dev/null \
    || fail "both checkout modes must emit real VERSION identity to the main-root trace"
fi
end_scenario "canonical sourceable libraries preserve checkout/worktree roots and trace identity"

# --- Result: one TAP plan line; non-zero exit iff any scenario failed ---------
tap_done
