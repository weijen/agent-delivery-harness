#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
cd "$ROOT"
unset PROJECT_STATUS_LIVE_TARGET
exec uv run pytest -q tests/src/test_project_status.py tests/src/test_project_status_contract.py tests/src/test_azure_boards.py tests/src/test_jira.py tests/src/test_project_status_e2e.py
