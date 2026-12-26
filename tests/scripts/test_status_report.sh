#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."
exec uv run pytest -q tests/src/test_status_report.py
