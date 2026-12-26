"""Offline delivery reports over synthetic, explicitly timed histories."""

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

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
