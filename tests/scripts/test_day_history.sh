#!/usr/bin/env bash
# harness-sensor-depends: .github/skills/owner-video/day_history.py .github/skills/owner-video/day_frames.py .github/skills/owner-video/day_recap.py .github/skills/owner-video/build_video.py scripts/lifecycle/status_report scripts/lifecycle/status.html tests/src/test_day_history.py
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run pytest -q tests/src/test_day_history.py
