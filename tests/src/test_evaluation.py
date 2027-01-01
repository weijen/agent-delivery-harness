"""Offline checks only. Never invoke a model."""

import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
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
    report = json.loads(result.stdout)
    assert isinstance(report, dict)
    return report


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


def budget(path: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(BIN / "evaluation_budget.py"), str(path), *args],
        text=True,
        capture_output=True,
    )


def reserve(
    path: Path, attempt: str, maximum: str = "7.86", stream: str = "pair"
) -> bool:
    result = budget(path, "reserve", stream, attempt, "--provider-bound", maximum)
    assert result.returncode in (0, 1), result.stderr
    return result.returncode == 0


def test_reconcile_before_next_operation_even_after_restart(tmp_path: Path) -> None:
    path = tmp_path / "ledger"
    budget(path, "init", "10", "0.794175").check_returncode()
    assert reserve(path, "before")
    assert not reserve(path, "after", "1")
    assert not reserve(path, "before", "1", "subagent")
    assert budget(path, "init", "10", "0").returncode != 0
    assert budget(path, "settle", "before", "unknown", "failed").returncode != 0
    assert not reserve(path, "retry", "1")
    budget(path, "settle", "before", "1.345825", "failed").check_returncode()
    assert budget(path, "settle", "before", "0", "failed").returncode != 0
    assert not reserve(path, "before")
    assert reserve(path, "retry")  # 2.14 settled, exactly 10 committed
    assert not reserve(path, "other", "0.000001", "worker")
    budget(path, "settle", "retry", "0.01", "completed").check_returncode()
    assert not reserve(path, "after")  # 2.15 settled
    status = json.loads(budget(path, "status").stdout)
    assert status["settled_usd"] == "2.150000"
    assert status["attempts"][0]["outcome"] == "failed"


def test_concurrent_reservations_share_one_balance(tmp_path: Path) -> None:
    path = tmp_path / "ledger"
    budget(path, "init", "10", "0").check_returncode()
    with ThreadPoolExecutor(2) as pool:
        results = list(
            pool.map(lambda name: reserve(path, name, "6", name), ["a", "b"])
        )
    assert sorted(results) == [False, True]
    assert not reserve(path, "third", "4", "c")
    winner = ["a", "b"][results.index(True)]
    budget(path, "settle", winner, "6", "completed").check_returncode()
    assert reserve(path, "third", "4", "c")


def test_no_implicit_or_unbounded_allowance(tmp_path: Path) -> None:
    path = tmp_path / "ledger"
    assert not reserve(path, "missing")
    budget(path, "init", "10", "0").check_returncode()
    for args in [
        (),
        ("--soft-limit", "1"),
        ("--provider-bound", "inf"),
        ("--provider-bound", "-1"),
        ("--provider-bound", "0.0000001"),
    ]:
        assert budget(path, "reserve", "pair", "trial", *args).returncode != 0
    assert reserve(path, "trial", "10")
    assert budget(path, "settle", "trial", "11", "failed").returncode != 0
    assert json.loads(budget(path, "status").stdout)["settled_usd"] == "11.000000"
    assert not reserve(path, "later", "1")
