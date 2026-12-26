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

cd "$ROOT"
if output="$(env -u PROJECT_STATUS_REPOSITORY PROJECT_STATUS_E2E=1 \
  UV_LOG="$UV_LOG" PATH="${TMP_DIR}:${PATH}" \
  tests/scripts/test_project_status_github_e2e.sh 2>&1)" || \
  [ -e "$UV_LOG" ] || ! grep -q PROJECT_STATUS_REPOSITORY <<<"$output"; then
  echo "FAIL: missing private fixture repository must stop before authentication: $output" >&2
  exit 1
fi
live=tests/scripts/test_project_status_github_e2e.sh
unrelated="$(scripts/validation/affected-sensors.sh --gate pre-pr README.md \
  scripts/lifecycle/status_report scripts/lifecycle/status.html \
  scripts/lifecycle/project_status scripts/lifecycle/status_core scripts/lifecycle/boards/text-file)"
if grep -Fxq "$live" <<<"$unrelated"; then
  echo "FAIL: unrelated changes require project credentials" >&2
  exit 1
fi
for path in scripts/lifecycle/boards/github tests/src/test_project_status_e2e.py; do
  related="$(scripts/validation/affected-sensors.sh --gate pre-pr "$path")"
  grep -Fxq "$live" <<<"$related" || {
    echo "FAIL: $path must select the live boundary" >&2
    exit 1
  }
done
echo "project-status E2E wrapper skips unconfigured CI safely"

# Exercise the profile and the actual sensor with a tiny, observable pytest suite.
export TEST_PYTHON CALLS="$TMP_DIR/calls"
TEST_PYTHON="$(uv run python -c 'import sys; print(sys.executable)')"
mkdir -p "$TMP_DIR/tests/scripts" "$TMP_DIR/tests/src"
cp tests/scripts/test_status_report.sh "$TMP_DIR/tests/scripts/"
cp tests/conftest.py "$TMP_DIR/tests/"
cat >"$TMP_DIR/uv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
shift
exec "$TEST_PYTHON" -m "$@"
EOF
cat >"$TMP_DIR/tests/src/test_status_report.py" <<'EOF'
import os
from pathlib import Path

def test_report():
    with Path(os.environ["CALLS"]).open("a") as log:
        log.write("report\n")
    assert not os.getenv("FAIL_REPORT")
EOF
cd "$TMP_DIR"
export PATH="$TMP_DIR:$PATH"
tests/scripts/test_status_report.sh
[ "$(wc -l <"$CALLS")" -eq 1 ] || { echo "FAIL: standalone sensor omitted pytest" >&2; exit 1; }
"$ROOT/scripts/validation/validate.sh" bash -ec '
  "$1/scripts/validation/python-gates.sh" test
  tests/scripts/test_status_report.sh
' bash "$ROOT"
[ "$(wc -l <"$CALLS")" -eq 2 ] || { echo "FAIL: duplicate pytest execution" >&2; exit 1; }
if FAIL_REPORT=1 "$ROOT/scripts/validation/python-gates.sh" test >"$TMP_DIR/failure" 2>&1; then
  echo "FAIL: failed Python test accepted" >&2
  exit 1
fi
grep -q '1 failed' "$TMP_DIR/failure"
