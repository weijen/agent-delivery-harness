"""Offline checks only. Never invoke a model."""

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

BIN: Path = Path(__file__).parents[1] / "evals/bin"


def run(*args: str, code: int = 0) -> dict[str, Any]:
    result = subprocess.run(
        [sys.executable, str(BIN / "evaluation.py"), *args],
        text=True,
        capture_output=True,
    )
    assert result.returncode == code, result.stderr
    return json.loads(result.stdout)


def test_evidence_plan_preserves_explicit_requirements() -> None:
    assert run("plan", "link") == {"checks": ["link"], "status": "planned"}
    assert run("plan", "behavior")["checks"] == ["regression", "runtime"]
    for change in ("behavior", "link"):
        plan = run("plan", change, "--require-comparison", code=1)
        assert plan["status"] == "blocked"
        assert plan["checks"] == [*run("plan", change)["checks"], "live-comparison"]
