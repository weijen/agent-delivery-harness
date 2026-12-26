#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

make_issue_status_fixture() {
  local fixture="${TMP_DIR}/issue-${1}"
  mkdir -p "${fixture}/bin" "${fixture}/scripts/lifecycle"
  cp "${ROOT}/scripts/lifecycle/issue-status.sh" "${fixture}/scripts/lifecycle/"
  cp -R "${ROOT}/scripts/lifecycle/"{project_status,status_core,boards} "${fixture}/scripts/lifecycle/"
  cat >"${fixture}/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'gh %s\n' "$*" >>"${CALL_LOG:?}"
case "$1 $2" in
  "issue view") printf 'status:todo\n' ;;
  "label create"|"issue edit") ;;
  "repo view") printf 'example/project\n' ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
SH
  cat >"${fixture}/bin/python3" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'python3 %s\n' "$*" >>"${CALL_LOG:?}"
exit "${SYNC_EXIT:-0}"
SH
  chmod +x "${fixture}/bin/gh" "${fixture}/bin/python3"
  printf '%s\n' "$fixture"
}

check_issue_status() {
  local configured="$1" fixture calls edit_line repo_line sync_line
  fixture="$(make_issue_status_fixture "$configured")"
  calls="${fixture}/calls"
  if [ "$configured" = configured ]; then
    FLEET_BOARD=12 CALL_LOG="$calls" PATH="${fixture}/bin:${PATH}" \
      "${fixture}/scripts/lifecycle/issue-status.sh" 42 in-progress >/dev/null \
      || fail "configured issue-status update failed"
    grep -Fq -- '--owner example --repo example/project --project 12 --issue 42' "$calls" \
      || fail "configured issue-status did not pass the issue to project_status"
    edit_line="$(grep -n '^gh issue edit ' "$calls" | cut -d: -f1)"
    repo_line="$(grep -n '^gh repo view ' "$calls" | cut -d: -f1)"
    sync_line="$(grep -n '^python3 ' "$calls" | cut -d: -f1)"
    [ "$edit_line" -lt "$repo_line" ] && [ "$repo_line" -lt "$sync_line" ] \
      || fail "project sync did not run after the issue status change"
    FLEET_BOARD=12 SYNC_EXIT=1 CALL_LOG="$calls" PATH="${fixture}/bin:${PATH}" \
      "${fixture}/scripts/lifecycle/issue-status.sh" 42 "done" >"${fixture}/out" 2>&1 \
      || fail "a board outage blocked the label update"
    grep -q 'sync' "${fixture}/out" || fail "missing sync recovery advice"
  else
    env -u FLEET_BOARD CALL_LOG="$calls" PATH="${fixture}/bin:${PATH}" \
      "${fixture}/scripts/lifecycle/issue-status.sh" 42 in-progress >/dev/null \
      || fail "unconfigured issue-status update failed"
    if grep -Eq '^(gh repo view|python3 )' "$calls"; then
      fail "unconfigured issue-status attempted project integration"
    fi
  fi
}

make_fleet_fixture() {
  local fixture="${TMP_DIR}/fleet-${1}"
  mkdir -p "${fixture}/bin" "${fixture}/repo/scripts"
  cp "${ROOT}/scripts/fleet.sh" "${fixture}/repo/scripts/"
  cp -R "${ROOT}/scripts/fleet" "${fixture}/repo/scripts/"
  mkdir -p "${fixture}/repo/scripts/lifecycle"
  cp -R "${ROOT}/scripts/lifecycle/"{project_status,status_core,boards} "${fixture}/repo/scripts/lifecycle/"
  git -C "${fixture}/repo" init -q
  cat >"${fixture}/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'gh %s\n' "$*" >>"${CALL_LOG:?}"
case "$1 $2" in
  "repo view") printf 'example/project\n' ;;
  "label create") ;;
  "api repos/example/project/issues/1")
    printf '{"state":"closed","labels":[]}\n' ;;
  "api repos/example/project/issues/1/sub_issues?per_page=100")
    cat <<'JSON'
[{"number":2,"state":"closed","labels":[{"name":"status:done"}],"html_url":"https://github.com/example/project/issues/2","issue_dependencies_summary":{"blocked_by":0}},{"number":3,"state":"closed","labels":[{"name":"status:done"}],"html_url":"https://github.com/example/project/issues/3","issue_dependencies_summary":{"blocked_by":0}}]
JSON
    ;;
  "project "*) echo "legacy project API used: $*" >&2; exit 1 ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
SH
  cat >"${fixture}/bin/python3" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'python3 %s\n' "$*" >>"${CALL_LOG:?}"
SH
  cat >"${fixture}/bin/docker" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  ps) ;;
  *) echo "unexpected docker $*" >&2; exit 1 ;;
esac
SH
  chmod +x "${fixture}/bin/gh" "${fixture}/bin/python3" "${fixture}/bin/docker"
  printf '%s\n' "$fixture"
}

check_fleet() {
  local configured="$1" fixture calls
  fixture="$(make_fleet_fixture "$configured")"
  calls="${fixture}/calls"
  if [ "$configured" = configured ]; then
    if ! FLEET_BOARD=12 FLEET_RUNTIME=container FLEET_IMAGE=fixture \
      CALL_LOG="$calls" PATH="${fixture}/bin:${PATH}" \
      "${fixture}/repo/scripts/fleet.sh" run 1 >"${fixture}/out" 2>&1; then
      cat "${fixture}/out" >&2
      fail "configured fleet run failed"
    fi
    grep -Fq -- '--owner example --repo example/project --project 12 --issue 2 --issue 3' "$calls" \
      || fail "configured fleet did not pass every changed issue to project_status"
  else
    if ! env -u FLEET_BOARD FLEET_RUNTIME=container FLEET_IMAGE=fixture \
      CALL_LOG="$calls" PATH="${fixture}/bin:${PATH}" \
      "${fixture}/repo/scripts/fleet.sh" run 1 >"${fixture}/out" 2>&1; then
      cat "${fixture}/out" >&2
      fail "unconfigured fleet run failed"
    fi
    if grep -Eq '^(gh project |python3 )' "$calls"; then
      fail "unconfigured fleet attempted project integration"
    fi
  fi
  if grep -q '^gh project ' "$calls"; then
    fail "fleet bypassed the shared project_status script"
  fi
}

check_issue_status configured
check_issue_status unconfigured
check_fleet configured
check_fleet unconfigured
echo "project-status entrypoint checks passed"
