#!/usr/bin/env bash
# harness-sensor-depends: .github/skills/owner-video/day_history.py tests/src/test_day_history.py
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run pytest -q tests/src/test_day_history.py
