"""Offline checks only. Never invoke a model."""

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

BIN: Path = Path(__file__).parents[1] / "evals/bin"
PAIR: Path = BIN.parent / "fixtures/skills/link-repair.json"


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


def test_offline_pair_detects_a_wrong_repair() -> None:
    report = run("compare", str(PAIR))
    assert report["mode"] == "offline" and report["changed"] is True
    before, after = report["attempts"]
    assert before["setup"] == after["setup"]
    assert [before["result"], after["result"]] == ["broken", "fixed"]
    assert after["actions"] == ["view", "replace:guide.md", "check"]
    assert before["actual_usd"] == after["actual_usd"] == "0"


@pytest.mark.parametrize(
    ("key", "value"),
    [
        ("options", ["--unknown"]),
        ("tools", {"view": True}),
        ("tools", {"view": True, "replace": False, "check": True}),
        ("task", "Use guide.md"),
        ("model", "other"),
        ("permissions", "all"),
    ],
)
def test_preflight_checks_both_arms_before_replay(
    tmp_path: Path, key: str, value: object
) -> None:
    pair = json.loads(PAIR.read_text())
    pair["candidate"]["setup"][key] = value
    path = tmp_path / "pair.json"
    path.write_text(json.dumps(pair))
    report = run("compare", str(path), code=1)
    assert report["attempts"] == [] and report["status"] == "invalid"


@pytest.mark.parametrize("result", [None, "broken"])
def test_invalid_report_retains_observed_attempts(
    tmp_path: Path, result: str | None
) -> None:
    pair = json.loads(PAIR.read_text())
    pair["candidate"]["result"] = result
    path = tmp_path / "pair.json"
    path.write_text(json.dumps(pair))
    report = run("compare", str(path), code=1)
    assert "changed" not in report and report["status"] == "invalid"
    assert report["attempts"][1]["result"] == "fixed"
