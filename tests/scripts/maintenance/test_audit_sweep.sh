#!/usr/bin/env bash
# harness-sensor-trigger: maintenance
# harness-sensor-depends: scripts/maintenance/audit-sweep.sh .github/prompts/audit-sweep.prompt.md .github/skills/* docs/harness-contract.yml scripts/install-harness.assets scripts/install-harness.dev.assets tests/harness-dev-sensors.txt
# test_audit_sweep.sh — regression sensor for the local audit-sweep driver
# (issue #258): scripts/maintenance/audit-sweep.sh runs the six audit skills, one fresh
# headless `copilot -p` session each, report-only, and consolidates the
# per-skill reports into one index.md roll-up. .github/prompts/audit-sweep.prompt.md
# is the one-shot entry.
#
# The sensor NEVER invokes the real Copilot CLI: dry-run and consolidation stay
# offline; execution uses a fake CLI to prove root anchoring and failure status.
#
# Legs:
#   A (audit-sweep-script)        dry-run lists exactly the six audit skills,
#                                 derived from .github/skills/ minus the three
#                                 non-audit skills; every command denies write;
#                                 subset args filter; unknown skill fails loudly;
#                                 script is shellcheck-clean.
#   B (audit-sweep-consolidation) --consolidate builds index.md with a merged
#                                 Findings roll-up (skill,severity,priority,file)
#                                 above per-skill sections.
#   C (audit-sweep-prompt)        the prompt references the script and index.md.
#
# Exit: 0 all legs pass · 1 any obligation missing.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SCRIPT="${ROOT}/scripts/maintenance/audit-sweep.sh"
PROMPT="${ROOT}/.github/prompts/audit-sweep.prompt.md"
CONVENTIONS="${ROOT}/.github/skills/_audit-conventions.md"
SKILLS_DIR="${ROOT}/.github/skills"

fails=0
fail() { printf 'FAIL: %s\n' "$*" >&2; fails=$((fails + 1)); }
note() { printf 'note: %s\n' "$*" >&2; }

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# --- Isolated PATH with a fake `copilot` that hard-fails if invoked ----------
BIN="${TMP_DIR}/bin"
mkdir -p "${BIN}"
cat > "${BIN}/copilot" <<'FAKE'
#!/usr/bin/env bash
echo "FAKE copilot invoked — --dry-run must NOT launch the CLI: $*" >&2
exit 97
FAKE
chmod +x "${BIN}/copilot"
for tool in bash sh env sed awk grep sort comm date mkdir cat printf dirname basename find head tr; do
  real="$(command -v "$tool" 2>/dev/null || true)"
  [ -n "$real" ] && ln -sf "$real" "${BIN}/$tool"
done
RUN_PATH="${BIN}:${PATH}"

# --- Expected six audit skills, derived from the skill directory -------------
# All skill subdirs minus the three non-audit skills. If this drifts from what
# the script emits, the leg-A comparison fails (drift caught both ways).
mapfile -t EXPECTED < <(
  find "${SKILLS_DIR}" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; \
    | grep -vxE 'code-review|create-pr|public-exposure-audit|copilot-log-review|harness-doctor' \
    | sort
)

[ -f "${SCRIPT}" ] || { fail "scripts/maintenance/audit-sweep.sh not found"; }
[ "${#EXPECTED[@]}" -eq 6 ] || note "expected six audit skills, derived ${#EXPECTED[@]}: ${EXPECTED[*]}"

# ============================================================================
# Leg A — driver behavior (--dry-run, subset, unknown, deny-write, shellcheck)
# ============================================================================
if [ -f "${SCRIPT}" ]; then
  # A1: --dry-run lists exactly the six audit skills, offline (fake copilot unused).
  dry_out="$(cd "${ROOT}" && PATH="${RUN_PATH}" bash "${SCRIPT}" --dry-run 2>&1)" || {
    fail "A1: --dry-run exited non-zero"; dry_out=""
  }
  grep -q 'FAKE copilot invoked' <<<"${dry_out}" \
    && fail "A1: --dry-run launched the copilot CLI (must stay offline)"

  mapfile -t GOT < <(
    for s in "${EXPECTED[@]}"; do
      grep -q -- "$s" <<<"${dry_out}" && printf '%s\n' "$s"
    done | sort
  )
  if [ "${#GOT[@]}" -ne "${#EXPECTED[@]}" ]; then
    fail "A1: --dry-run did not name all six audit skills (got ${#GOT[@]}: ${GOT[*]})"
  fi
  # No non-audit skill should appear as a swept skill.
  for bad in code-review create-pr public-exposure-audit harness-doctor; do
    grep -qw -- "$bad" <<<"${dry_out}" \
      && fail "A1: --dry-run swept a non-audit skill: ${bad}"
  done

  # A2: every generated command denies write.
  cmd_lines="$(printf '%s\n' "${dry_out}" | grep -c -- '--deny-tool' || true)"
  [ "${cmd_lines}" -ge 6 ] \
    || fail "A2: fewer than six commands carry --deny-tool (got ${cmd_lines})"
  # A stricter check: any line naming a skill command must include --deny-tool write.
  while IFS= read -r line; do
    case "$line" in
      *copilot*) grep -q -- '--deny-tool write' <<<"$line" \
        || fail "A2: a copilot command line omits --deny-tool write: ${line}" ;;
    esac
  done <<< "${dry_out}"

  # A3: subset selection filters correctly.
  sub_out="$(cd "${ROOT}" && PATH="${RUN_PATH}" bash "${SCRIPT}" --dry-run find-duplicates security-audit 2>&1)" \
    || fail "A3: subset --dry-run exited non-zero"
  grep -q -- 'find-duplicates' <<<"${sub_out}" \
    || fail "A3: subset missing find-duplicates"
  grep -q -- 'security-audit' <<<"${sub_out}" \
    || fail "A3: subset missing security-audit"
  grep -qw -- 'find-over-design' <<<"${sub_out}" \
    && fail "A3: subset leaked a non-selected skill (find-over-design)"

  # A4: unknown skill name fails loudly (non-zero + message).
  if cd "${ROOT}" && PATH="${RUN_PATH}" bash "${SCRIPT}" --dry-run not-a-real-skill >"${TMP_DIR}/unk.out" 2>&1; then
    fail "A4: unknown skill name did not fail (expected non-zero)"
  else
    grep -qi 'unknown\|not.*skill\|no such\|invalid' "${TMP_DIR}/unk.out" \
      || fail "A4: unknown skill failure was not loud (no explanatory message)"
  fi
fi

# Reports can quote private findings, so the default report folder must stay ignored.
git -C "${ROOT}" check-ignore -q logs/audit/run/report.md \
  || fail "A6: logs/audit/ reports are not ignored by Git"

# A5: shellcheck-clean (skip if shellcheck absent).
if command -v shellcheck >/dev/null 2>&1 && [ -f "${SCRIPT}" ]; then
  shellcheck "${SCRIPT}" >"${TMP_DIR}/sc.out" 2>&1 \
    || { fail "A5: audit-sweep.sh is not shellcheck-clean"; cat "${TMP_DIR}/sc.out" >&2; }
else
  note "A5: shellcheck not available — skipping lint assertion"
fi

# ============================================================================
# Leg B — consolidation: index.md roll-up over fake per-skill reports
# ============================================================================
if [ -f "${SCRIPT}" ]; then
  RUN_DIR="${TMP_DIR}/run"
  mkdir -p "${RUN_DIR}"
  cat > "${RUN_DIR}/find-duplicates.md" <<'MD'
# find-duplicates

## Findings
| Severity | Priority | File | Finding |
| --- | --- | --- | --- |
| MAJOR | Fix now | scripts/a.sh | duplicated block |
| MAJOR | Fix now | scripts/a.sh | duplicated block |
MD
  cat > "${RUN_DIR}/security-audit.md" <<'MD'
# security-audit

## Findings
| Severity | Priority | File | Finding |
| --- | --- | --- | --- |
| CRITICAL | Fix now | scripts/b.sh | hardcoded token |
MD
  cat > "${RUN_DIR}/find-over-design.md" <<'MD'
# find-over-design

## Findings
| Severity | File | Finding |
| --- | --- | --- |
| MINOR | scripts/c.sh | malformed report table |
MD
  cat > "${RUN_DIR}/dead-code-detection.md" <<'MD'
# dead-code-detection

## Findings
| Severity | Priority | File | Finding |
| --- | --- | --- | --- |
| MINOR | Defer-accept | scripts/d.sh | incomplete child finding |

> audit-sweep: `dead-code-detection` FAILED to complete.
MD
  cat > "${RUN_DIR}/sync-docs.md" <<'MD'
# sync-docs

## Findings
| Severity | Priority | File | Finding |
| --- | --- | --- | --- |
MD

  if cd "${ROOT}" && PATH="${RUN_PATH}" bash "${SCRIPT}" --consolidate "${RUN_DIR}" >"${TMP_DIR}/cons.out" 2>&1; then
    idx="${RUN_DIR}/index.md"
    [ -f "${idx}" ] || fail "B: --consolidate did not write index.md"
    if [ -f "${idx}" ]; then
      # Roll-up table keyed (skill, severity, priority, file): a Skill column header.
      grep -qiE '\|[[:space:]]*skill[[:space:]]*\|' "${idx}" \
        || fail "B: index.md roll-up table missing a Skill column"
      # Each fake finding surfaces in the roll-up prefixed with its skill.
      grep -qE 'find-duplicates.*MAJOR|MAJOR.*find-duplicates' "${idx}" \
        || fail "B: roll-up missing the find-duplicates MAJOR row"
      grep -qE 'security-audit.*CRITICAL|CRITICAL.*security-audit' "${idx}" \
        || fail "B: roll-up missing the security-audit CRITICAL row"
      rollup="$(awk '/^---$/ { exit } { print }' "${idx}")"
      duplicate_count="$(printf '%s\n' "${rollup}" | grep -Fxc '| find-duplicates | MAJOR | Fix now | scripts/a.sh | duplicated block |' || true)"
      [ "${duplicate_count}" -eq 1 ] \
        || fail "B: duplicate finding must appear exactly once in the roll-up (got ${duplicate_count})"
      grep -Fxc '| security-audit | CRITICAL | Fix now | scripts/b.sh | hardcoded token |' <<<"${rollup}" \
        >/dev/null || fail "B: roll-up fields do not match the security-audit finding"
      incomplete="$(awk '/^## Findings$/ { exit } { print }' "${idx}")"
      grep -Fq 'find-over-design' <<<"${incomplete}" \
        || fail "B: malformed findings table was not identified as incomplete"
      grep -Fq 'dead-code-detection' <<<"${incomplete}" \
        || fail "B: failed child report was not identified as incomplete"
      grep -Fq 'sync-docs' <<<"${incomplete}" \
        && fail "B: valid empty findings table was incorrectly marked incomplete"
      grep -Fq '| dead-code-detection | MINOR | Defer-accept | scripts/d.sh | incomplete child finding |' <<<"${rollup}" \
        && fail "B: incomplete child finding was included in the confirmed roll-up"
      # Per-skill sections present below the roll-up.
      grep -q 'find-duplicates' "${idx}" || fail "B: index.md missing find-duplicates section"
      grep -q 'security-audit' "${idx}" || fail "B: index.md missing security-audit section"
    fi
  else
    fail "B: --consolidate <dir> exited non-zero"
    cat "${TMP_DIR}/cons.out" >&2
  fi

  EMPTY_DIR="${TMP_DIR}/empty-reports"
  mkdir -p "${EMPTY_DIR}"
  if cd "${ROOT}" && PATH="${RUN_PATH}" bash "${SCRIPT}" --consolidate "${EMPTY_DIR}" >"${TMP_DIR}/empty.out" 2>&1; then
    grep -Fq 'No per-skill reports found.' "${EMPTY_DIR}/index.md" \
      || fail "B: empty consolidation was not identified as incomplete"
  else
    fail "B: --consolidate rejected an empty report directory"
    cat "${TMP_DIR}/empty.out" >&2
  fi
fi

# ============================================================================
# Leg C — one-shot prompt references the script + index.md
# ============================================================================
if [ -f "${PROMPT}" ]; then
  first_line="$(sed -n '1p' "${PROMPT}")"
  [ "${first_line}" = '---' ] || fail "C: prompt missing YAML frontmatter"
  grep -q '^agent: *agent$' "${PROMPT}" || fail "C: prompt does not select agent: agent"
  grep -q 'scripts/maintenance/audit-sweep.sh' "${PROMPT}" \
    || fail "C: prompt does not reference ./scripts/maintenance/audit-sweep.sh"
  grep -q 'index.md' "${PROMPT}" || fail "C: prompt does not reference index.md"
else
  fail "C: .github/prompts/audit-sweep.prompt.md not found"
fi
if [ -f "${CONVENTIONS}" ]; then
  grep -Fxq '| Severity | Priority | File | Finding |' "${CONVENTIONS}" \
    || fail "C: shared conventions do not specify the exact findings header"
  grep -Fxq '| --- | --- | --- | --- |' "${CONVENTIONS}" \
    || fail "C: shared conventions do not specify the exact findings separator"
  for priority in 'Fix now' 'Plan first' 'Defer-accept'; do
    grep -Fq "${priority}" "${CONVENTIONS}" \
      || fail "C: shared conventions lost the ${priority} priority vocabulary"
  done
else
  fail "C: .github/skills/_audit-conventions.md not found"
fi

# Canonical maintenance identities remain source-only and uniquely discovered.
for identity in scripts/maintenance/audit-sweep.sh tests/scripts/maintenance/test_audit_sweep.sh; do
  old="${identity/maintenance\//}"
  [ ! -e "${ROOT}/${old}" ] || fail "flat duplicate remains: ${old}"
  if grep -Fxq "$identity" "${ROOT}/scripts/install-harness.assets" "${ROOT}/scripts/install-harness.dev.assets"; then
    fail "maintainer asset selected for installation: ${identity}"
  fi
  awk -v path="$identity" '
    /^  - from:/ { selected=0 }
    /^    to:/ { selected=($2==path) }
    selected && /^    audience: source-only$/ { found=1 }
    END { exit !found }
  ' "${ROOT}/docs/harness-contract.yml" || fail "source-only layout identity missing: ${identity}"
done
discovered="$("${ROOT}/scripts/validation/affected-sensors.sh" --list)"
[ "$(grep -Fxc tests/scripts/maintenance/test_audit_sweep.sh <<<"$discovered")" -eq 1 ] \
  || fail "audit sensor discovery is not unique"
if grep -E '/(lib|helpers|fixtures)/' <<<"$discovered"; then fail "discovery included helper"; fi

# The real driver runs fake child processes from its checkout, not caller cwd,
# continues after a failing child and still consolidates both reports.
mkdir -p "${TMP_DIR}/unrelated cwd"
export AUDIT_PROBE_LOG="${TMP_DIR}/invocations"
export AUDIT_PROMPT_LOG="${TMP_DIR}/prompts"
cat >"${BIN}/copilot" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$PWD" >>"$AUDIT_PROBE_LOG"
printf '%s\n' "$*" >>"$AUDIT_PROMPT_LOG"
case "$*" in *'--deny-tool write'*) ;; *) exit 98 ;; esac
printf '| Severity | Priority | File | Finding |\n| --- | --- | --- | --- |\n| LOW | Defer | fixture | fake report |\n'
case "$*" in *'`find-duplicates`'*) exit 17 ;; *) exit 0 ;; esac
FAKE
rc=0
(cd "${TMP_DIR}/unrelated cwd" && PATH="$RUN_PATH" AUDIT_LOG_ROOT="${TMP_DIR}/audit reports" \
  "$SCRIPT" find-duplicates security-audit) >"${TMP_DIR}/run.out" 2>&1 || rc=$?
[ "$rc" -eq 1 ] || fail "child failure must propagate as exit 1, got ${rc}"
[ "$(wc -l <"$AUDIT_PROBE_LOG" | tr -d ' ')" -eq 2 ] || fail "sweep did not execute both children"
[ "$(wc -l <"$AUDIT_PROMPT_LOG" | tr -d ' ')" -eq 2 ] || fail "sweep did not send both child prompts"
grep -Fq 'exact Markdown table header and separator' "$AUDIT_PROMPT_LOG" \
  || fail "child prompt did not specify the exact findings table contract"
if grep -Fxv "$ROOT" "$AUDIT_PROBE_LOG"; then fail "child cwd escaped command checkout"; fi
index="$(find "${TMP_DIR}/audit reports" -name index.md -print)"
[ -f "$index" ] || fail "failed child prevented consolidation"
if [ -f "$index" ]; then
  grep -Fq 'security-audit | LOW' "$index" || fail "later child report lost"
  grep -Fq 'FAILED to complete' "$index" || fail "failure marker lost"
  rollup="$(awk '/^---$/ { exit } { print }' "$index")"
  grep -Fq 'find-duplicates | LOW' <<<"${rollup}" \
    && fail "B: failed child finding appeared in the confirmed roll-up"
  grep -Fq '## find-duplicates' "$index" || fail "failed child details were removed"
  grep -Fq '| LOW | Defer | fixture | fake report |' "$index" \
    || fail "failed child details were not preserved"
  incomplete="$(awk '/^## Findings$/ { exit } { print }' "$index")"
  grep -Fq 'find-duplicates' <<<"${incomplete}" \
    || fail "child failure was not identified in the incomplete-reports summary"
  grep -Fq "find-duplicates (see ${index%/index.md}/find-duplicates.md)" "${TMP_DIR}/run.out" \
    || fail "failed child and its report were not identified in driver output"
fi
grep -Fq 'all 2 skill(s) completed' "${TMP_DIR}/run.out" \
  && fail "partial sweep was reported as fully completed"
mkdir -p "${TMP_DIR}/unrelated cwd/relative reports"
printf '# A report\n' >"${TMP_DIR}/unrelated cwd/relative reports/probe.md"
(cd "${TMP_DIR}/unrelated cwd" && "$SCRIPT" --consolidate 'relative reports') >/dev/null \
  || fail "relative consolidation failed"
[ -f "${TMP_DIR}/unrelated cwd/relative reports/index.md" ] || fail "consolidation changed caller-relative argument"

# Empty discovery is a setup failure, not the exit status used for failed children.
NO_SKILLS_ROOT="${TMP_DIR}/no skills"
mkdir -p "${NO_SKILLS_ROOT}/scripts/maintenance" "${NO_SKILLS_ROOT}/.github/skills"
cp "${SCRIPT}" "${NO_SKILLS_ROOT}/scripts/maintenance/audit-sweep.sh"
no_skills_rc=0
(cd "${NO_SKILLS_ROOT}" && PATH="${RUN_PATH}" AUDIT_LOG_ROOT="${NO_SKILLS_ROOT}/reports" \
  bash "${NO_SKILLS_ROOT}/scripts/maintenance/audit-sweep.sh") \
  >"${TMP_DIR}/no-skills.out" 2>&1 || no_skills_rc=$?
[ "${no_skills_rc}" -eq 2 ] \
  || fail "empty discovery must return setup exit 2, got ${no_skills_rc}"
grep -q 'no audit skills discovered' "${TMP_DIR}/no-skills.out" \
  || fail "empty discovery did not explain the setup failure"
[ ! -e "${NO_SKILLS_ROOT}/reports" ] \
  || fail "empty discovery created a report directory without running children"

if [ "${fails}" -ne 0 ]; then
  printf '\n%d audit-sweep obligation(s) failed.\n' "${fails}" >&2
  exit 1
fi
printf 'audit-sweep driver, consolidation, and prompt all honored (%d audit skills)\n' "${#EXPECTED[@]}"
