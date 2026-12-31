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
mkdir -p "$TMP_DIR/repo/tests/scripts" "$TMP_DIR/repo/tests/src"
mkdir -p "$TMP_DIR/repo/scripts/"{lib,lifecycle,validation} "$TMP_DIR/repo/.github"
cp scripts/init.sh "$TMP_DIR/repo/scripts/"
cp scripts/lifecycle/init.sh "$TMP_DIR/repo/scripts/lifecycle/"
cp scripts/lib/{test-budget,github-identity}-lib.sh "$TMP_DIR/repo/scripts/lib/"
cp scripts/validation/python-gates.sh "$TMP_DIR/repo/scripts/validation/"
cp -R profiles "$TMP_DIR/repo/"
cat >"$TMP_DIR/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  "auth token") echo fixture ;;
  "api user") echo fixture-user ;;
  "auth status") exit 0 ;;
  *) exit 1 ;;
esac
EOF
printf '#!/usr/bin/env bash\nexit 1\n' >"$TMP_DIR/az"
chmod +x "$TMP_DIR/gh" "$TMP_DIR/az"
cp tests/scripts/test_status_report.sh "$TMP_DIR/repo/tests/scripts/"
cp tests/conftest.py "$TMP_DIR/repo/tests/"
cat >"$TMP_DIR/uv" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "$*" in
  "run pytest"*) ;;
  "run python"*) echo configured; exit 0 ;;
  *) exit 0 ;;
esac
shift
exec "$TEST_PYTHON" -m "$@"
EOF
cat >"$TMP_DIR/repo/tests/src/test_status_report.py" <<'EOF'
import os
from pathlib import Path

def test_report():
    assert "GH_TOKEN" not in os.environ
    with Path(os.environ["CALLS"]).open("a") as log:
        log.write("report\n")
    assert not os.getenv("FAIL_REPORT")
EOF
cd "$TMP_DIR/repo"
export PATH="$TMP_DIR:$PATH"
git init -q -b main
git config user.name Fixture
git config user.email test@example.invalid
git config commit.gpgsign false
printf '__pycache__/\n.pytest_cache/\n.github/harness-identity.env\n' >.gitignore
printf 'HARNESS_GH_ACCOUNT=fixture-user\nHARNESS_GIT_EMAIL=test@example.invalid\n' >.github/harness-identity.env
echo original >uv.lock
printf '[project]\nname = "agent-delivery-harness-trace-tools"\n' >pyproject.toml
touch tests/harness-dev-sensors.txt
git add .
git commit -qm baseline
unset GH_TOKEN GITHUB_TOKEN PROJECT_STATUS_LIVE_TARGET
tests/scripts/test_status_report.sh
[ "$(wc -l <"$CALLS")" -eq 1 ] || { echo "FAIL: standalone sensor omitted pytest" >&2; exit 1; }
"$ROOT/scripts/validation/validate.sh" bash -eu -s -- "$ROOT" "$TMP_DIR" <<'SH'
profile() { "$1/scripts/validation/python-gates.sh" test; }
sensor() {
  : >"$CALLS"
  tests/scripts/test_status_report.sh
  [ "$(wc -l <"$CALLS")" -eq "$2" ] || { echo "FAIL: $1: unexpected pytest executions" >&2; exit 1; }
}
sensor missing 1
unset CI REQUIRE_AZ GH_TOKEN GITHUB_TOKEN HARNESS_GH_ACCOUNT HARNESS_GIT_NAME HARNESS_GIT_EMAIL
unset UV_FROZEN UV_PROJECT_ENVIRONMENT UV_OFFLINE
./scripts/init.sh
sensor after-init 0
PROJECT_STATUS_LIVE_TARGET=fixture sensor live 1
profile "$1"
sensor unchanged 0
echo '# changed' >>tests/src/test_status_report.py
sensor source 1
git restore tests/src/test_status_report.py
echo changed >uv.lock
sensor lockfile 1
echo original >uv.lock
REPORT_MODE=other sensor environment 1
echo '# changed' >>"$2/uv"
sensor toolchain 1
git commit -q --allow-empty -m candidate
profile "$1"
git commit -q --allow-empty -m another
sensor candidate 1
profile "$1"
key="$("$TEST_PYTHON" -c 'import hashlib, os; print(hashlib.sha256(os.getcwdb()).hexdigest())')"
printf '["tests/src/test_status_report.py::test_report"]' >"$HARNESS_TEST_SESSION/pytest-$key.json"
sensor corrupt 1
profile "$1"
if FAIL_REPORT=1 profile "$1" >"$2/failure" 2>&1; then
  echo "FAIL: failed Python test accepted" >&2
  exit 1
fi
grep -q '1 failed' "$2/failure"
sensor failed 1
SH
