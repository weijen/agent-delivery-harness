"""Offline delivery reports over synthetic, explicitly timed histories."""

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

import pytest

CLI: Path = Path(__file__).parents[1] / "evals/bin/delivery_timing.py"
INCIDENT: str = "669d29b3d7b3bff4"
SESSION: str = "00000000-0000-4000-8000-000000000001"


def stamp(second: int) -> str:
    return f"2026-01-01T00:{second // 60:02}:{second % 60:02}Z"


def event(second: int, kind: str, call: str, **data: object) -> str:
    return json.dumps(
        {"timestamp": stamp(second), "type": kind, "data": {"toolCallId": call, **data}}
    )


def review(second: int, kind: str, call: str) -> str:
    return event(second, "subagent." + kind, call, agentName="code-review-subagent")


def tool(start: int, end: int, call: str, description: str) -> list[str]:
    return [
        event(
            start,
            "tool.execution_start",
            call,
            name="bash",
            arguments={"description": description},
        ),
        event(end, "tool.execution_complete", call),
    ]


def run(root: Path, *args: str, end: int = 60) -> dict[str, Any]:
    result = subprocess.run(
        [
            sys.executable,
            str(CLI),
            "--issue",
            "42",
            "--start",
            stamp(0),
            "--cutoff",
            stamp(end),
            *args,
        ],
        cwd=root,
        text=True,
        capture_output=True,
    )
    assert result.returncode == 0, result.stderr
    assert "PRIVATE" not in result.stdout + result.stderr
    return dict(json.loads(result.stdout))


def test_correlated_review_and_confirmed_restart(tmp_path: Path) -> None:
    history = [
        event(0, "session.start", "", sessionId=SESSION),
        event(
            0,
            "tool.execution_start",
            "a",
            name="edit_file",
            arguments={"body": "PRIVATE"},
        ),
        event(5, "tool.execution_complete", "a"),
        review(15, "failed", "r"),  # late delivery of the start
        review(10, "started", "r"),
        review(22, "started", "retry"),
        review(30, "completed", "retry"),
        *tool(30, 35, "fix", "Repair review finding"),
        *tool(35, 40, "ci", "Wait for CI"),
        *tool(40, 50, "dep", "Wait for dependency"),
        *tool(50, 60, "ask", "Wait for owner"),
    ]
    (tmp_path / "log").write_text("\n".join(history))
    (tmp_path / "alerts").write_text(
        f"{stamp(17)} #42 Review interrupted · coordinator to investigate · incident {INCIDENT}\n"
    )
    (tmp_path / "trace").write_text(
        json.dumps(
            {
                "schema_version": 1,
                "timestamp": stamp(10),
                "span": "lifecycle",
                "harness.issue": 42,
                "harness.version": "0.1.0",
                "harness.lifecycle_step": "preflight",
                "harness.duration_ms": 5000,
            }
        )
    )
    args = (
        "--events",
        "log",
        "--trace",
        "trace",
        "--alerts",
        "alerts",
        "--recovery",
        f"{INCIDENT}=worker1:6",
    )

    report = run(tmp_path, *args, "--avoidable", INCIDENT)

    incident = report["incidents"][0]
    assert incident["termination_to_detection_us"] == 2_000_000
    assert incident["detection_to_recovery_us"] == 5_000_000
    assert [(row["category"], row["sources"]) for row in report["evidence"]] == [
        ("implementation", ["worker1:2", "worker1:3"]),
        ("validation", ["trace:1"]),
        ("independent_review", ["worker1:5", "worker1:4"]),
        ("avoidable_handoff", ["alerts:1", "worker1:6", "confirmation:1"]),
        ("independent_review", ["worker1:6", "worker1:7"]),
        ("repair", ["worker1:8", "worker1:9"]),
        ("ci", ["worker1:10", "worker1:11"]),
        ("dependency_wait", ["worker1:12", "worker1:13"]),
        ("owner_wait", ["worker1:14", "worker1:15"]),
    ]
    assert not any(
        row["category"] == "avoidable_handoff"
        for row in run(tmp_path, *args)["evidence"]
    )


@pytest.mark.parametrize("observed,meets", [(94, False), (95, True), (96, True)])
def test_parallel_pilot_reconciles_once(
    tmp_path: Path, observed: int, meets: bool
) -> None:
    (tmp_path / "a").write_text(
        "\n".join(
            [
                *tool(0, observed, "x", "Wait for dependency"),
                review(10, "started", "first"),
                review(25, "failed", "first"),
                review(30, "started", "retry"),
                review(40, "completed", "retry"),
            ]
        )
    )
    (tmp_path / "b").write_text(
        "\n".join(
            [
                *tool(20, 50, "x", "Wait for CI"),
                event(
                    32,
                    "tool.execution_start",
                    "check",
                    arguments={"command": "./scripts/run-sensors.sh green"},
                ),
                event(37, "tool.execution_complete", "check"),
                event(
                    34, "tool.execution_start", "inner", arguments={"command": "pytest"}
                ),
                event(36, "tool.execution_complete", "inner"),
            ]
        )
    )
    report = run(tmp_path, "--events", "a", "--events", "b", "--events", "b", end=100)

    totals = report["wall_us"]
    assert sum(totals.values()) == report["elapsed_us"] == 100_000_000
    assert totals["validation"] == 5_000_000
    assert totals["independent_review"] == 20_000_000
    assert totals["ci"] == 15_000_000
    assert totals["dependency_wait"] == (observed - 40) * 1_000_000
    assert totals["unknown"] == (100 - observed) * 1_000_000
    assert report["coverage_percent"] == observed
    assert report["meets_95_percent"] is meets
    assert report["unknown_intervals_us"] == [[observed * 1_000_000, 100_000_000]]


def test_missing_reviewer_and_unplaced_sensor_are_not_downtime(tmp_path: Path) -> None:
    (tmp_path / "trace").write_text(
        json.dumps(
            {
                "schema_version": 1,
                "timestamp": stamp(10),
                "span": "agent",
                "harness.issue": 42,
                "harness.version": "0.1.0",
                "harness.lifecycle_step": "review_verdict",
                "harness.review_event_id": "r",
            }
        )
    )
    (tmp_path / "log").write_text(
        "\n".join(
            [
                *tool(0, 3000, "owner", "Wait for owner"),
                review(3000, "started", "review"),
                review(3100, "completed", "review"),
                *tool(3020, 3010, "clock", "Wait for CI"),
                "{",
            ]
        )
    )
    (tmp_path / "sensors.tsv").write_text(
        "sensor\telapsed_ms\texit_status\tlog\nsynthetic.sh\t43321\t1\tPRIVATE\n"
    )
    report = run(
        tmp_path,
        "--trace",
        "trace",
        "--events",
        "log",
        "--sensors",
        "sensors.tsv",
        end=3060,
    )

    assert report["wall_us"]["owner_wait"] == 3_000_000_000
    assert report["unknown_intervals_us"] == [[3_000_000_000, 3_060_000_000]]
    assert report["wall_us"]["avoidable_handoff"] == 0
    assert report["wall_us"]["independent_review"] == 0
    assert report["exclusions"]["worker1:6"] == "clock reversed"
    assert report["exclusions"]["worker1:4"] == "after observation"
    assert report["exclusions"]["worker1:3"] == "missing or ambiguous terminal"
    assert report["exclusions"]["worker1:7"] == "invalid record or clock"
    assert report["unplaced_sensors"] == [
        {"source": "sensors1:2", "elapsed_ms": 43321, "exit_status": 1}
    ]
