#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

UV_LOG="${TMP_DIR}/uv.log"
cat >"${TMP_DIR}/uv" <<'EOF'
#!/usr/bin/env bash
touch "${UV_LOG:?}"
EOF
chmod +x "${TMP_DIR}/uv"

if output="$(env -u PROJECT_STATUS_E2E -u PROJECT_STATUS_REPOSITORY \
  -u PROJECT_STATUS_E2E_ISSUE -u PROJECT_STATUS_E2E_BLOCKER \
  CI=true UV_LOG="$UV_LOG" PATH="${TMP_DIR}:${PATH}" \
  "${ROOT}/tests/scripts/test_project_status_github_e2e.sh" 2>&1)"; then
  status=0
else
  status=$?
fi

[ "$status" -eq 0 ] || {
  echo "FAIL: CI without project credentials must skip, got ${status}: ${output}" >&2
  exit 1
}
grep -q 'SKIP:' <<<"$output" || {
  echo "FAIL: CI skip must be explicit: ${output}" >&2
  exit 1
}
[ ! -e "$UV_LOG" ] || {
  echo "FAIL: CI skip must not start uv or contact GitHub" >&2
  exit 1
}

if output="$(env -u CI -u PROJECT_STATUS_E2E -u PROJECT_STATUS_REPOSITORY \
  -u PROJECT_STATUS_E2E_ISSUE -u PROJECT_STATUS_E2E_BLOCKER \
  UV_LOG="$UV_LOG" PATH="${TMP_DIR}:${PATH}" \
  "${ROOT}/tests/scripts/test_project_status_github_e2e.sh" 2>&1)"; then
  status=0
else
  status=$?
fi

[ "$status" -eq 2 ] || {
  echo "FAIL: local run without opt-in must fail, got ${status}: ${output}" >&2
  exit 1
}
grep -q 'PROJECT_STATUS_E2E=1' <<<"$output" || {
  echo "FAIL: local failure must explain the required opt-in: ${output}" >&2
  exit 1
}
[ ! -e "$UV_LOG" ] || {
  echo "FAIL: missing local opt-in must not start uv or contact GitHub" >&2
  exit 1
}

echo "project-status E2E wrapper skips unconfigured CI safely"
