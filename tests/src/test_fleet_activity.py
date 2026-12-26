"""Synthetic process host signals, with no GitHub or Copilot connection."""

import json
import runpy
import uuid
from pathlib import Path
from unittest.mock import patch

ACTIVITY = runpy.run_path(str(Path(__file__).parents[2] / "scripts/fleet/activity"))


def review_event(second: int, kind: str, call: str | None) -> str:
    return (
        json.dumps(
            {
                "timestamp": f"2026-01-01T00:00:{second:02d}Z",
                "type": f"subagent.{kind}",
                "data": {"agentName": "code-review-subagent", "toolCallId": call},
            }
        )
        + "\n"
    )


def review_log(root: Path, events: str) -> None:
    worker = root / "42"
    worker.mkdir(parents=True)
    (worker / "id").write_text(str(uuid.uuid4()))
    (worker / "log.jsonl").write_text(events)


def test_worker_dies_before_handback(tmp_path: Path) -> None:
    root = tmp_path / "fleet/10"
    review_log(
        root, review_event(1, "started", "a") + review_event(2, "completed", "a")
    )
    with patch("subprocess.run") as probe:
        probe.return_value.returncode = 0
        live = ACTIVITY["observe"](root, {}, {}, 10)
        assert live["42"]["state"] == "returned"
        probe.return_value.returncode = 1
        stopped = ACTIVITY["observe"](root, {}, live, 20)
        ACTIVITY["observe"](root, {}, stopped, 30)
    assert stopped["42"]["state"] == "exited"
    alerts = (root / "events.log").read_text().splitlines()
    assert len(alerts) == 1 and "review returned before handback" in alerts[0]


def test_retry_between_polls(tmp_path: Path) -> None:
    root = tmp_path / "fleet/10"
    review_log(
        root,
        review_event(1, "started", "a")
        + review_event(2, "failed", "a")
        + review_event(3, "started", "b"),
    )
    with patch("subprocess.run") as probe:
        probe.return_value.returncode = 0
        first = ACTIVITY["observe"](root, {}, {}, 10)
        assert first["42"]["state"] == "reviewing"
        assert (root / "events.log").read_text().count("Review interrupted") == 1
        with (root / "42/log.jsonl").open("a") as stream:
            stream.write(review_event(4, "failed", "b"))
        second = ACTIVITY["observe"](root, {}, first, 20)
        ACTIVITY["observe"](root, {}, second, 30)
    assert (root / "events.log").read_text().count("Review interrupted") == 2


def test_uncorrelated_review_is_not_worker_progress(tmp_path: Path) -> None:
    root = tmp_path / "fleet/10"
    review_log(root, review_event(1, "started", None))
    with patch("subprocess.run") as probe:
        probe.return_value.returncode = 0
        assert ACTIVITY["observe"](root, {}, {}, 10)["42"]["state"] == "unknown"


def test_prior_round_cannot_clear_a_later_attempt(tmp_path: Path) -> None:
    trace = tmp_path / "trace.jsonl"
    verdict = {
        "harness.issue": 42,
        "harness.lifecycle_step": "review_verdict",
        "harness.review_event_id": "round-a",
        "harness.reviewed_sha": "abcdef1" + "0" * 33,
    }
    trace.write_text(
        '{"timestamp":"2026-01-01T00:00:00Z","harness.issue":42,"harness.commit":"abcdef1",'
        '"gen_ai.tool.name":"create-pr.prepare","harness.outcome":"pass"}\n'
        + json.dumps(dict(verdict, timestamp="2026-01-01T00:00:03Z"))
        + "\n"
        + json.dumps(dict(verdict, timestamp="2026-01-01T00:00:06Z"))
        + "\n"
    )
    for terminal, expected in (("failed", "interrupted"), ("completed", "returned")):
        log = tmp_path / "log.jsonl"
        log.write_text(
            review_event(1, "started", "a")
            + review_event(2, "completed", "a")
            + review_event(4, "started", "b")
            + review_event(5, terminal, "b")
        )
        session = ACTIVITY["Session"]("fixture")
        session.read(log)
        assert session.observation(trace, 42, True)["state"] == expected


def test_review_wait_and_delayed_handback(tmp_path: Path) -> None:
    trace = tmp_path / "trace.jsonl"
    trace.write_text(
        '{"timestamp":"2026-01-01T00:00:00Z","harness.issue":42,"harness.commit":"abcdef1",'
        '"gen_ai.tool.name":"create-pr.prepare","harness.outcome":"pass"}\n'
    )
    session = ACTIVITY["Session"]("fixture")
    now = ACTIVITY["stamp"]("2026-01-01T00:00:02Z")
    review = {"agentName": "code-review-subagent", "toolCallId": "review"}
    session.consume(now, {"type": "subagent.started", "data": review})
    session.consume(
        now + 1, {"type": "subagent.failed", "data": {"toolCallId": "unrelated"}}
    )
    assert session.observation(trace, 42, True)["state"] == "reviewing"
    session.consume(now + 1800, {"type": "subagent.completed", "data": review})
    with trace.open("a") as out:
        print(
            json.dumps(
                {
                    "timestamp": "2026-01-01T00:30:03Z",
                    "harness.issue": 42,
                    "harness.lifecycle_step": "review_verdict",
                    "harness.reviewed_sha": "c" * 40,
                }
            ),
            file=out,
        )
    assert session.observation(trace, 42, True)["state"] == "returned"
    with trace.open("a") as out:
        print(
            json.dumps(
                {
                    "timestamp": "2026-01-01T00:30:04Z",
                    "harness.issue": 42,
                    "harness.lifecycle_step": "review_verdict",
                    "harness.reviewed_sha": "abcdef1" + "0" * 33,
                }
            ),
            file=out,
        )
    assert session.observation(trace, 42, True)["state"] == "working"
    session.consume(now + 1810, {"type": "abort", "data": {"reason": "user"}})
    assert session.observation(trace, 42, False)["state"] == "cancelled"


def test_worker_exit_and_monitoring_gap(tmp_path: Path) -> None:
    root = tmp_path / "fleet/10"
    directory = root / "42"
    directory.mkdir(parents=True)
    (directory / "id").write_text(str(uuid.uuid4()))
    log = directory / "log.jsonl"
    log.write_text(
        '{"type":"session.start","timestamp":"2026-01-01T00:00:00Z","data":{}}\n'
    )
    observe = ACTIVITY["observe"]
    sessions: dict[str, object] = {}
    start = ACTIVITY["stamp"]("2026-01-01T00:00:00Z")
    with patch("subprocess.run") as probe:
        probe.return_value.returncode = 0
        active = observe(root, sessions, {}, start)
        probe.return_value.returncode = 1
        stopped = observe(root, sessions, active, start + ACTIVITY["POLL"])
        assert stopped["42"]["state"] == "exited"
        assert stopped["42"]["observed"] - start <= 60
        resumed = observe(root, {}, stopped, start + 120)
        assert (
            resumed["42"]["gap"]
            and len((root / "events.log").read_text().splitlines()) == 1
        )
        probe.return_value.returncode = 2
        assert observe(root, {}, resumed, start + 121)["42"]["state"] == "unknown"


def test_out_of_order_terminal_signal_and_partial_line(tmp_path: Path) -> None:
    path = tmp_path / "log.jsonl"
    session = ACTIVITY["Session"]("fixture")
    call = {"agentName": "code-review-subagent", "toolCallId": "first"}
    failed = {
        "type": "subagent.failed",
        "timestamp": "2026-01-01T00:00:02Z",
        "data": call,
    }
    started = {
        **failed,
        "type": "subagent.started",
        "timestamp": "2026-01-01T00:00:01Z",
    }
    path.write_text(json.dumps(failed) + "\n" + json.dumps(started)[:-1])
    session.read(path)
    with path.open("a") as out:
        out.write("}\n")
    session.read(path)
    assert session.observation(tmp_path / "absent", 42, True)["state"] == "interrupted"


def test_cancelled_reviewer_notifies_once_without_exposing_payload(
    tmp_path: Path,
) -> None:
    root = tmp_path / "fleet/10"
    directory = root / "42"
    directory.mkdir(parents=True)
    (directory / "id").write_text(str(uuid.uuid4()))
    log = directory / "log.jsonl"
    log.write_text(
        '{"type":"subagent.started","timestamp":"2026-01-01T00:00:00Z","agentId":"a",'
        '"data":{"agentName":"code-review-subagent","toolCallId":"r"}}\n'
        '{"type":"abort","timestamp":"2026-01-01T00:00:02Z","agentId":"a",'
        '"data":{"reason":"private text"}}\n'
    )
    with patch("subprocess.run") as probe:
        probe.return_value.returncode = 0
        first = ACTIVITY["observe"](root, {}, {}, 10)
        ACTIVITY["observe"](root, {}, first, 20)
    assert first["42"]["state"] == "cancelled"
    assert len((root / "events.log").read_text().splitlines()) == 1
    assert "private text" not in (root / "events.log").read_text()


def test_live_wait_ends_only_with_its_own_tool_call(tmp_path: Path) -> None:
    session = ACTIVITY["Session"]("fixture")
    trace = tmp_path / "absent"
    session.consume(
        1,
        {
            "type": "tool.execution_start",
            "data": {
                "toolCallId": "w",
                "arguments": {"command": "gh pr checks 1 --watch"},
            },
        },
    )
    session.consume(
        2, {"type": "tool.execution_complete", "data": {"toolCallId": "other"}}
    )
    assert session.observation(trace, 42, True)["state"] == "ci"
    session.consume(3, {"type": "tool.execution_complete", "data": {"toolCallId": "w"}})
    assert session.observation(trace, 42, True)["state"] == "working"
