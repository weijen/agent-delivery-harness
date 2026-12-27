#!/usr/bin/env bash
# harness-sensor-trigger: relevant
# harness-sensor-depends: tests/evals/bin/delivery_timing.py tests/src/test_delivery_timing.py scripts/fleet/activity
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run pytest -q tests/src/test_delivery_timing.py
