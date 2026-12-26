"""Read one issue's local evidence without running or modifying the harness."""

import argparse
import hashlib
import itertools
import json
import re
from collections import Counter, defaultdict
from collections.abc import Iterator
from dataclasses import asdict, dataclass, field
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

type Row = dict[str, Any]
EPOCH: datetime = datetime(1970, 1, 1, tzinfo=UTC)
MICROSECOND: timedelta = timedelta(microseconds=1)
REVIEWER: str = "code-review-subagent"
PRIORITY: tuple[str, ...] = (
    "validation",
    "independent_review",
    "repair",
    "implementation",
    "ci",
    "owner_wait",
    "dependency_wait",
    "avoidable_handoff",
    "unknown",
)


def timestamp(value: str) -> int:
    instant = datetime.fromisoformat(value)
    if instant.tzinfo is None:
        raise ValueError("time zone required")
    return (instant - EPOCH) // MICROSECOND


@dataclass(frozen=True, order=True)
class Point:
    at: int
    source: str


@dataclass(order=True)
class Interval:
    start_us: int
    end_us: int
    category: str
    sources: list[str]


def tool_category(data: Row) -> str | None:
    args = data.get("arguments")
    if isinstance(args, dict):
        label = str(args.get("description", "")).lower()
        for prefix, category in (
            ("wait for owner", "owner_wait"),
            ("wait for dependenc", "dependency_wait"),
            ("wait for ci", "ci"),
            ("repair review finding", "repair"),
        ):
            if label.startswith(prefix):
                return category
        command = str(args.get("command", ""))
        if re.match(r"gh (pr checks|run watch)\b", command):
            return "ci"
        if re.match(
            r"(?:\./scripts/(?:run-sensors|init|validation/validate)\.sh|(?:uv run )?pytest)\b",
            command,
        ):
            return "validation"
    if data.get("name", data.get("toolName")) in {
        "edit_file",
        "edit",
        "create",
        "apply_patch",
        "str_replace_editor",
    }:
        return "implementation"
    return None


@dataclass
class Report:
    issue: int
    start: int
    end: int
    evidence: list[Interval] = field(default_factory=list)
    exclusions: dict[str, str] = field(default_factory=dict)
    failures: dict[str, Point] = field(default_factory=dict)
    starts: dict[str, Point] = field(default_factory=dict)
    incidents: list[Row] = field(default_factory=list)
    unplaced: list[Row] = field(default_factory=list)

    def wall_time(self) -> Row:
        elapsed = self.end - self.start
        changes: dict[int, Counter[str]] = defaultdict(Counter)
        for span in self.evidence:
            changes[span.start_us][span.category] += 1
            changes[span.end_us][span.category] -= 1

        totals = dict.fromkeys(PRIORITY, 0)
        unknown = []
        active: Counter[str] = Counter()
        for left, right in itertools.pairwise(sorted({0, elapsed, *changes})):
            active.update(changes[left])
            category = next((key for key in PRIORITY if active[key]), "unknown")
            totals[category] += right - left
            if category == "unknown":
                unknown.append([left, right])
        attributed = elapsed - totals["unknown"]
        return dict(
            elapsed_us=elapsed,
            attributed_us=attributed,
            wall_us=totals,
            unknown_intervals_us=unknown,
            coverage_percent=100 * attributed / elapsed,
            meets_95_percent=100 * attributed >= 95 * elapsed,
        )

    def sensors(self, path: Path, name: str) -> None:
        # sensors.tsv has elapsed time but no absolute start or end.
        with path.open() as stream:
            if stream.readline().rstrip() != "sensor\telapsed_ms\texit_status\tlog":
                self.exclusions[name] = "invalid sensor header"
                return
            for line, row in enumerate(stream, 2):
                source = f"{name}:{line}"
                try:
                    _, duration, result, _ = row.split("\t", 3)
                    elapsed, status = int(duration), int(result)
                    if min(elapsed, status) < 0:
                        raise ValueError
                except ValueError:
                    self.exclusions[source] = "invalid sensor result"
                    continue
                self.unplaced.append(
                    dict(source=source, elapsed_ms=elapsed, exit_status=status)
                )

    def rows(self, path: Path, name: str) -> Iterator[tuple[Point, Row]]:
        with path.open("rb") as stream:
            for line, raw in enumerate(stream, 1):
                source = f"{name}:{line}"
                try:
                    row = json.loads(raw)
                    if not isinstance(row, dict):
                        raise ValueError
                    at = timestamp(row.get("timestamp", ""))
                except TypeError, ValueError, OverflowError:
                    self.exclusions[source] = "invalid record or clock"
                    continue
                if at > self.end:
                    self.exclusions[source] = "after observation"
                    continue
                yield Point(at, source), row

    def add(self, category: str, first: Point, last: Point, *extra: str) -> None:
        if last.at < first.at:
            self.exclusions[last.source] = "clock reversed"
        elif last.at <= self.start:
            self.exclusions[last.source] = "before observation"
        elif last.at > first.at:
            refs = list(dict.fromkeys((first.source, last.source, *extra)))
            self.evidence.append(
                Interval(
                    max(0, first.at - self.start), last.at - self.start, category, refs
                )
            )

    def trace(self, path: Path) -> None:
        for point, row in self.rows(path, "trace"):
            if row.get("harness.issue") != self.issue or row.get("schema_version") != 1:
                self.exclusions[point.source] = "different issue or trace version"
                continue
            step = row.get("harness.lifecycle_step")
            tool = str(row.get("gen_ai.tool.name", ""))
            if step in ("preflight", "review_gate_approve") or tool.startswith(
                ("review-gate.", "check-feature-list")
            ):
                duration = row.get("harness.duration_ms")
                if type(duration) is int and duration >= 0:
                    self.add(
                        "validation",
                        Point(point.at - 1000 * duration, point.source),
                        point,
                    )
                    continue
            self.exclusions[point.source] = "no measured activity interval"

    def worker(self, path: Path, name: str) -> None:
        session = path.with_name("id")
        identity = (
            session.read_text().strip()
            if path.name == "log.jsonl" and session.is_file()
            else name
        )
        beginnings: dict[tuple[str, str, str], list[tuple[Point, str, str]]] = (
            defaultdict(list)
        )
        endings: dict[tuple[str, str, str], list[tuple[Point, str, str]]] = defaultdict(
            list
        )
        for point, row in self.rows(path, name):
            data = row.get("data")
            if not isinstance(data, dict):
                continue
            kind = row.get("type")
            if kind in ("session.start", "session.resume"):
                if isinstance(value := data.get("sessionId"), str) and value:
                    identity = value
                continue
            call = data.get("toolCallId")
            agent = str(row.get("agentId") or "")
            if not isinstance(call, str) or not call.strip():
                if kind == "subagent.started" and data.get("agentName") == REVIEWER:
                    self.exclusions[point.source] = "missing reviewer call"
                continue
            review = (identity, "review", call)
            tool = (identity, "tool", call)
            if kind == "subagent.started" and data.get("agentName") == REVIEWER:
                beginnings[review].append((point, "independent_review", agent))
            elif kind in (
                "subagent.failed",
                "subagent.completed",
                "subagent.cancelled",
            ):
                endings[review].append((point, kind, agent))
            elif not agent and kind == "tool.execution_start":
                if category := tool_category(data):
                    beginnings[tool].append((point, category, agent))
                elif data.get("name") != "task":
                    self.exclusions[point.source] = "unclassified tool"
            elif not agent and kind == "tool.execution_complete":
                endings[tool].append((point, kind, agent))
                if data.get("success") is False:
                    endings[review].append((point, "failed tool", agent))

        for key, starts in beginnings.items():
            first, category, reviewer = starts[0]
            if len(starts) != 1:
                self.exclusions[first.source] = "ambiguous start"
                continue
            if category == "independent_review":
                self.starts[first.source] = first
            ends = endings[key]
            native = [end for end in ends if end[1] != "failed tool"]
            if len(native or ends) != 1:
                self.exclusions[first.source] = "missing or ambiguous terminal"
                continue
            last, outcome, agent = (native or ends)[0]
            if reviewer and agent and reviewer != agent:
                self.exclusions[last.source] = "different reviewer"
                continue
            self.add(category, first, last)
            if outcome in ("subagent.failed", "failed tool") and first.at <= last.at:
                # Match the process observer's Session.attempt(), not its display label.
                token = f"{key[0]}:{key[2]}:{first.at / 1_000_000}"
                self.failures[hashlib.sha256(token.encode()).hexdigest()[:16]] = last

    def interruptions(self, args: argparse.Namespace) -> None:
        alerts: dict[str, Point] = {}
        if args.alerts:
            with args.alerts.open() as stream:
                for line, text in enumerate(stream, 1):
                    match = re.match(
                        rf"(\S+) #{self.issue} Review interrupted .* · incident ([a-f0-9]{{16}})$",
                        text,
                    )
                    if not match:
                        continue
                    ref = f"alerts:{line}"
                    try:
                        observed = timestamp(match[1])
                    except ValueError, OverflowError:
                        self.exclusions[ref] = "invalid alert clock"
                        continue
                    if self.start <= observed <= self.end:
                        alerts[match[2]] = min(
                            alerts.get(match[2], Point(observed, ref)),
                            Point(observed, ref),
                        )
        for incident, stop in self.failures.items():
            alert = alerts.get(incident)
            if stop.at < self.start and not alert:
                continue
            sources = [stop.source]
            detection = recovery = None
            if alert and alert.at >= stop.at:
                detection = alert.at - stop.at
                sources.append(alert.source)
                refs = [
                    ref
                    for key, _, ref in (item.partition("=") for item in args.recovery)
                    if key == incident
                ]
                if (
                    len(refs) == 1
                    and (retry := self.starts.get(refs[0]))
                    and retry.at >= alert.at
                ):
                    recovery = retry.at - alert.at
                    sources.append(retry.source)
                    if incident in args.avoidable:
                        self.add(
                            "avoidable_handoff",
                            alert,
                            retry,
                            f"confirmation:{args.avoidable.index(incident) + 1}",
                        )
                elif refs:
                    self.exclusions[alert.source] = (
                        "unverified recovery or clock reversed"
                    )
            elif alert:
                self.exclusions[alert.source] = "clock reversed"
            self.incidents.append(
                dict(
                    sources=sources,
                    termination_to_detection_us=detection,
                    detection_to_recovery_us=recovery,
                )
            )
        for key in alerts.keys() - self.failures.keys():
            self.exclusions[alerts[key].source] = "no matching termination"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--issue", required=True, type=int)
    parser.add_argument("--start", required=True, type=timestamp)
    end = parser.add_mutually_exclusive_group(required=True)
    end.add_argument("--finish", type=timestamp)
    end.add_argument("--cutoff", type=timestamp)
    parser.add_argument("--events", action="append", default=[], type=Path)
    parser.add_argument("--trace", type=Path)
    parser.add_argument("--alerts", type=Path)
    parser.add_argument("--sensors", action="append", default=[], type=Path)
    parser.add_argument(
        "--recovery", action="append", default=[], metavar="INCIDENT=workerN:LINE"
    )
    parser.add_argument("--avoidable", action="append", default=[], metavar="INCIDENT")
    args = parser.parse_args()
    report = Report(
        args.issue, args.start, args.cutoff if args.finish is None else args.finish
    )
    if report.end <= report.start or report.issue < 1:
        parser.error("expected positive issue and observation window")
    try:
        if args.trace:
            report.trace(args.trace)
        for n, path in enumerate(args.events, 1):
            report.worker(path, f"worker{n}")
        for n, path in enumerate(args.sensors, 1):
            report.sensors(path, f"sensors{n}")
        report.interruptions(args)
    except OSError, UnicodeError:
        parser.error("cannot read supplied local evidence")
    print(
        json.dumps(
            dict(
                issue=report.issue,
                start=(EPOCH + report.start * MICROSECOND).isoformat(),
                end=(EPOCH + report.end * MICROSECOND).isoformat(),
                end_kind="finish" if args.finish is not None else "cutoff",
                **report.wall_time(),
                unplaced_sensors=report.unplaced,
                evidence=[asdict(span) for span in sorted(report.evidence)],
                incidents=report.incidents,
                exclusions=report.exclusions,
            ),
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
