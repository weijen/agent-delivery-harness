#!/usr/bin/env bash
# harness-sensor-stage: boundary
# harness-sensor-trigger: relevant
# harness-sensor-depends: scripts/lifecycle/project_status scripts/lifecycle/status_core scripts/lifecycle/boards/github scripts/lifecycle/boards/text-file tests/src/test_project_status_e2e.py tests/src/project_status_fixture.py tests/src/test_project_status.py
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
if [ "${PROJECT_STATUS_E2E:-}" != "1" ]; then
  if [ -n "${CI:-}" ]; then
    echo "SKIP: project-status E2E needs explicit GitHub project credentials" >&2
    exit 0
  fi
  echo "set PROJECT_STATUS_E2E=1 and PROJECT_STATUS_REPOSITORY to run the real-project test" >&2
  exit 2
fi
: "${PROJECT_STATUS_REPOSITORY:?Set PROJECT_STATUS_REPOSITORY to a private synthetic repository}"
case "${1:-github}" in
  github|azure|jira) export PROJECT_STATUS_LIVE_TARGET="${1:-github}" ;;
  *) echo "Expected github, azure or jira" >&2; exit 2 ;;
esac

cd "$ROOT"
# shellcheck source=scripts/lib/github-identity-lib.sh
source scripts/lib/github-identity-lib.sh
harness_identity_activate "$ROOT"
exec uv run pytest -qs tests/src/test_project_status_e2e.py
