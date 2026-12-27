"""Offline delivery reports over synthetic, explicitly timed histories."""

import json
import runpy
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


@pytest.mark.parametrize(
    ("category", "seconds", "state"),
    [("independent_review", 1800, "reviewing"), ("ci", 1200, "ci")],
)
def test_healthy_fleet_wait(
    tmp_path: Path, category: str, seconds: int, state: str
) -> None:
    observer = runpy.run_path(str(CLI.parents[3] / "scripts/fleet/activity"))
    session = observer["Session"](SESSION)
    if state == "reviewing":
        start, finish = review(0, "started", "r"), review(seconds, "completed", "r")
    else:
        start, finish = tool(0, seconds, "ci", "Wait for CI")
    log = tmp_path / "log.jsonl"
    log.write_text(
        event(0, "session.start", "", sessionId=SESSION) + "\n" + start + "\n"
    )
    session.read(log)
    trace = tmp_path / "trace.jsonl"
    observed = observer["stamp"](stamp(seconds))
    item = session.observation(trace, 42, True)
    assert observer["describe"](dict(item, observed=observed), observed).startswith(
        observer["LABELS"][state]
    )
    assert not list(session.interruptions(trace, 42, set()))

    with log.open("a") as stream:
        print(finish, file=stream)
    session.read(log)
    assert session.observation(trace, 42, True)["state"] == (
        "returned" if state == "reviewing" else "working"
    )
    report = run(tmp_path, "--events", log.name, end=seconds)
    assert report["wall_us"][category] == seconds * 1_000_000
    assert not report["incidents"] and not report["confirmed_avoidable_us"]
    print(category, "controlled clock", stamp(0), stamp(seconds))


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
    assert report["confirmed_avoidable_us"] == 5_000_000
    assert report["recovery_interventions"] == 1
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
    unconfirmed = run(tmp_path, *args)
    assert not any(
        row["category"] == "avoidable_handoff" for row in unconfirmed["evidence"]
    )
    assert unconfirmed["confirmed_avoidable_us"] is None
    assert unconfirmed["unknown_intervals_us"] == [[15_000_000, 22_000_000]]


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
    assert report["review_rounds"] == 1
    assert report["actionable_failed_rounds"] is None
    assert report["exclusions"]["worker1:6"] == "clock reversed"
    assert report["exclusions"]["worker1:4"] == "after observation"
    assert report["exclusions"]["worker1:3"] == "missing or ambiguous terminal"
    assert report["exclusions"]["worker1:7"] == "invalid record or clock"
    assert report["unplaced_sensors"] == [
        {"source": "sensors1:2", "elapsed_ms": 43321, "exit_status": 1}
    ]
    assert report["confidence"] == "limited"
    assert report["first_pass_ci"] is None
    assert report["recovery_interventions"] is None
    assert report["cost"]["worker1"] is None


def test_signal_windows_identity_and_measured_zero(tmp_path: Path) -> None:
    verdict = {
        "schema_version": 1,
        "span": "agent",
        "timestamp": stamp(40),
        "harness.issue": 42,
        "harness.version": "0.1.0",
        "harness.lifecycle_step": "review_verdict",
        "harness.review_mode": "full",
        "harness.reviewed_sha": "a" * 40,
        "harness.outcome": "fail",
        "harness.summary": "PRIVATE",
    }
    variants: list[dict[str, object]] = [
        {"harness.review_event_id": "first"},
        {},  # same SHA and mode bridge to first
        {
            "harness.review_event_id": "second",
            "harness.review_mode": "repair",
            "harness.actionable": "false",
        },
        {"harness.review_event_id": "late", "timestamp": stamp(61)},
        {"harness.review_event_id": "other", "harness.issue": 41},
    ]
    (tmp_path / "trace").write_text(
        "\n".join(json.dumps(verdict | changes) for changes in variants)
    )
    (tmp_path / "log").write_text(
        "\n".join(
            [
                event(0, "session.usage_checkpoint", "", totalNanoAiu=800),
                event(
                    42,
                    "session.compaction_complete",
                    "",
                    copilotUsage={"tokenDetails": {"totalNanoAiu": 800}},
                ),
                event(62, "session.usage_checkpoint", "", totalNanoAiu=1000),
            ]
        )
    )
    job = {
        "started_at": stamp(1),
        "completed_at": stamp(51),
        "status": "completed",
        "run_attempt": 1,
        "conclusion": "failure",
    }
    (tmp_path / "job").write_text(json.dumps(job))
    args = ("--trace", "trace", "--events", "log", "--ci-job", "job")

    report = run(tmp_path, *args)

    assert report["review_rounds"] == 2
    assert report["actionable_failed_rounds"] == 1
    assert report["cost"]["worker1"] == {
        "nano_aiu_delta": 0,
        "sources": ["worker1:1", "worker1:2"],
    }
    assert report["first_pass_ci"] is False
    assert report["wall_us"]["ci"] == 50_000_000
    assert report["wall_us"]["independent_review"] == 0

    with (tmp_path / "trace").open("a") as stream:
        stream.write("\n" + json.dumps(verdict | {"harness.review_event_id": "third"}))
    with (tmp_path / "log").open("a") as stream:
        stream.write("\n" + event(23, "session.usage_checkpoint", "", totalNanoAiu=5))
    (tmp_path / "job").write_text(
        json.dumps(job | {"run_attempt": 2, "conclusion": "success"})
    )
    ambiguous = run(tmp_path, *args)
    assert ambiguous["review_rounds"] is None
    assert ambiguous["first_pass_ci"] is None
    assert ambiguous["cost"]["worker1"] is None


def test_worker_exit_has_detection_but_no_precise_stop_clock(tmp_path: Path) -> None:
    (tmp_path / "alerts").write_text(
        f"{stamp(17)} #42 Worker exited without handoff · coordinator to investigate · incident {INCIDENT}\n"
    )
    (tmp_path / "log").write_text(event(20, "session.resume", "", sessionId=SESSION))
    report = run(
        tmp_path,
        "--alerts",
        "alerts",
        "--events",
        "log",
        "--recovery",
        f"{INCIDENT}=worker1:1",
    )
    assert report["incidents"][0]["termination_to_detection_us"] is None
    assert report["incidents"][0]["detection_to_recovery_us"] == 3_000_000
    assert report["confirmed_avoidable_us"] is None
    assert report["wall_us"]["unknown"] == 60_000_000


def test_resume_does_not_join_old_calls_or_duplicate_interventions(
    tmp_path: Path,
) -> None:
    (tmp_path / "log").write_text(
        "\n".join(
            [
                event(0, "session.start", "", sessionId=SESSION),
                event(1, "tool.execution_start", "orphan", name="edit_file"),
                event(20, "session.resume", "", sessionId=SESSION),
                event(22, "tool.execution_complete", "orphan"),
                *tool(23, 30, "next", "Wait for CI"),
            ]
        )
    )
    report = run(tmp_path, "--events", "log", "--events", "log")
    assert report["unknown_intervals_us"] == [[0, 23_000_000], [30_000_000, 60_000_000]]
    assert report["recovery_interventions"] is None


def test_late_start_before_resume_cannot_join_new_attempt(tmp_path: Path) -> None:
    history = [
        event(0, "session.start", "", sessionId=SESSION),
        event(20, "session.resume", "", sessionId=SESSION),
        event(1, "tool.execution_start", "old", name="edit_file"),
        event(60, "tool.execution_complete", "old"),
    ]
    (tmp_path / "log").write_text("\n".join(history))
    report = run(tmp_path, "--events", "log")

    assert report["wall_us"]["unknown"] == 60_000_000
    assert not report["meets_95_percent"]


def test_reviewer_abort_bounds_later_failed_tool(tmp_path: Path) -> None:
    started = json.loads(review(0, "started", "r"))
    history = [
        json.dumps(started | {"agentId": "a"}),
        json.dumps(
            {"timestamp": stamp(2), "type": "abort", "agentId": "a", "data": {}}
        ),
        event(60, "tool.execution_complete", "r", success=False),
    ]
    (tmp_path / "log").write_text("\n".join(history))
    report = run(tmp_path, "--events", "log")

    assert report["wall_us"]["independent_review"] <= 2_000_000
    assert report["wall_us"]["unknown"] >= 58_000_000


def test_conflicting_review_duration_is_visible(tmp_path: Path) -> None:
    completed = json.loads(review(60, "completed", "r"))
    completed["data"]["durationMs"] = 1000
    (tmp_path / "log").write_text(
        review(0, "started", "r") + "\n" + json.dumps(completed)
    )
    report = run(tmp_path, "--events", "log")

    assert report["confidence"] == "limited"
    assert "worker1:2" in report["exclusions"]


def test_parallel_wait_does_not_hide_missing_reviewer_timing(tmp_path: Path) -> None:
    history = [*tool(0, 60, "wait", "Wait for owner"), review(55, "completed", "lost")]
    (tmp_path / "log").write_text("\n".join(history))
    report = run(tmp_path, "--events", "log")

    assert report["wall_us"]["independent_review"] == 0
    assert "worker1:3" in report["exclusions"]
    assert report["confidence"] == "limited"


def test_reviewer_abort_preserves_detection_and_linked_retry(tmp_path: Path) -> None:
    history = [
        event(0, "session.start", "", sessionId=SESSION),
        json.dumps(json.loads(review(10, "started", "r")) | {"agentId": "a"}),
        json.dumps(
            {"timestamp": stamp(12), "type": "abort", "agentId": "a", "data": {}}
        ),
        event(15, "tool.execution_complete", "r", success=False),
        review(24, "started", "retry"),
        review(30, "completed", "retry"),
    ]
    (tmp_path / "log").write_text("\n".join(history))
    (tmp_path / "alerts").write_text(
        f"{stamp(17)} #42 Paused or cancelled · check owner intent · "
        f"last activity 2026-01-01 00:00:12 UTC · incident {INCIDENT}\n"
    )
    report = run(
        tmp_path,
        "--events",
        "log",
        "--alerts",
        "alerts",
        "--recovery",
        f"{INCIDENT}=worker1:5",
    )

    assert report["recovery_interventions"] == 1
    assert report["incidents"][0]["termination_to_detection_us"] == 5_000_000
    assert report["incidents"][0]["detection_to_recovery_us"] == 7_000_000
    assert report["confirmed_avoidable_us"] is None
