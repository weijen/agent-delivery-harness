#!/usr/bin/env bash
# harness-sensor-trigger: relevant
# harness-sensor-depends: tests/evals/bin/evaluation.py tests/evals/bin/evaluation_budget.py tests/src/test_evaluation.py
set -euo pipefail
cd "$(dirname "$0")/../.."
exec uv run pytest -q tests/src/test_evaluation.py
