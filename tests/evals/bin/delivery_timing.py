"""Read one issue's local evidence without running or modifying the harness."""

import argparse
import hashlib
import itertools
import json
import re
from bisect import bisect_right
from collections import Counter, defaultdict
from collections.abc import Iterator
from dataclasses import asdict, dataclass, field
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

type Row = dict[str, Any]
type Call = tuple[str, int, str, str]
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


def review_counts(
    verdicts: list[tuple[str, str, bool]],
) -> tuple[int | None, int | None]:
    # Match economics_review_event_summary: bridge a legacy coordinate only
    # when it identifies at most one explicit event.
    events: dict[str, set[str]] = defaultdict(set)
    for event, coordinate, _ in verdicts:
        if coordinate and event:
            events[coordinate].add(event)
    rounds: dict[tuple[str, str], bool] = {}
    for event, coordinate, failed in verdicts:
        if not event:
            if not coordinate or len(events[coordinate]) > 1:
                return None, None
            event = next(iter(events[coordinate]), "")
        key = ("event", event) if event else ("legacy", coordinate)
        rounds[key] = failed or rounds.get(key, False)
    return len(rounds), sum(rounds.values())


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
    terminations: dict[str, Point] = field(default_factory=dict)
    starts: dict[str, Point] = field(default_factory=dict)
    incidents: list[Row] = field(default_factory=list)
    unplaced: list[Row] = field(default_factory=list)
    resumes: dict[str, Point] = field(default_factory=dict)
    cost: dict[str, Row | None] = field(default_factory=dict)
    verdict_sources: list[str] = field(default_factory=list)
    rounds: int | None = None
    failed_rounds: int | None = None
    first_pass: bool | None = None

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
        confirmed = any(i["confirmed"] for i in self.incidents)
        return dict(
            elapsed_us=elapsed,
            attributed_us=attributed,
            confirmed_avoidable_us=totals["avoidable_handoff"] if confirmed else None,
            confidence="limited" if unknown or self.exclusions else "fully covered",
            wall_us=totals,
            unknown_intervals_us=unknown,
            coverage_percent=100 * attributed / elapsed,
            meets_95_percent=100 * attributed >= 95 * elapsed,
        )

    def ci_job(self, path: Path) -> None:
        try:
            job = json.loads(path.read_bytes())
            if not isinstance(job, dict) or job.get("status") != "completed":
                raise ValueError
            start = timestamp(job["started_at"])
            end = timestamp(job["completed_at"])
            if end > self.end or end < start or end < self.start:
                raise ValueError
        except KeyError, TypeError, ValueError, OverflowError:
            self.exclusions["ci-job"] = "invalid, incomplete or out-of-window job"
            return
        self.add("ci", Point(start, "ci-job"), Point(end, "ci-job"))
        if (
            type(job.get("run_attempt")) is int
            and job["run_attempt"] == 1
            and job.get("conclusion") in ("success", "failure")
        ):
            self.first_pass = job["conclusion"] == "success"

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
        verdicts = []
        observed = False
        outcomes_known = True
        for point, row in self.rows(path, "trace"):
            if row.get("harness.issue") != self.issue or row.get("schema_version") != 1:
                self.exclusions[point.source] = "different issue or trace version"
                continue
            step = row.get("harness.lifecycle_step")
            tool = str(row.get("gen_ai.tool.name", ""))
            if point.at >= self.start:
                observed = True
                if step == "review_verdict":
                    event = row.get("harness.review_event_id")
                    sha = row.get("harness.reviewed_sha")
                    mode = row.get("harness.review_mode")
                    coordinate = ""
                    if (
                        isinstance(sha, str)
                        and sha
                        and mode in ("full", "concise", "repair")
                    ):
                        coordinate = f"{sha}:{mode}"
                    outcome = row.get("harness.outcome")
                    outcomes_known &= outcome in ("pass", "fail")
                    failed = outcome == "fail" and row.get(
                        "harness.actionable"
                    ) not in ("false", False)
                    verdicts.append(
                        (event if isinstance(event, str) else "", coordinate, failed)
                    )
                    self.verdict_sources.append(point.source)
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
        if observed:
            self.rounds, self.failed_rounds = review_counts(verdicts)
            if not outcomes_known:
                self.failed_rounds = None

    def worker(self, path: Path, name: str) -> None:
        session = path.with_name("id")
        identity = (
            session.read_text().strip()
            if path.name == "log.jsonl" and session.is_file()
            else name
        )
        beginnings: dict[Call, list[tuple[Point, str, str]]] = defaultdict(list)
        endings: dict[Call, list[tuple[Point, str, str]]] = defaultdict(list)
        aborts: dict[tuple[int, str], list[Point]] = defaultdict(list)
        durations: dict[str, object] = {}
        # Index only the boundaries, not the workers' prompts or tool payloads.
        # Late records belong to the attempt active at their timestamp.
        boundaries = []
        for point, row in self.rows(path, name):
            if row.get("type") in ("session.start", "session.resume"):
                data = row.get("data")
                value = data.get("sessionId") if isinstance(data, dict) else None
                boundaries.append((point, value if isinstance(value, str) else ""))
                self.resumes[point.source] = point
        times = []
        sessions = [identity]
        for boundary, session_id in sorted(boundaries):
            times.append(boundary.at)
            sessions.append(session_id or sessions[-1])
        usage: list[tuple[Point, int, str]] = []
        for point, row in self.rows(path, name):
            data = row.get("data")
            kind = row.get("type")
            if not isinstance(data, dict) or not isinstance(kind, str):
                self.exclusions[point.source] = "invalid event"
                continue
            attempt = bisect_right(times, point.at)
            identity = sessions[attempt]
            if kind in ("session.usage_checkpoint", "session.compaction_complete"):
                details: object = data
                if kind == "session.compaction_complete":
                    counters = data.get("copilotUsage")
                    details = (
                        counters.get("tokenDetails")
                        if isinstance(counters, dict)
                        else None
                    )
                counter = (
                    details.get("totalNanoAiu") if isinstance(details, dict) else None
                )
                if type(counter) is int and counter >= 0:
                    usage.append((point, counter, identity))
                else:
                    self.exclusions[point.source] = "missing or invalid usage"
                continue
            call = data.get("toolCallId")
            agent = str(row.get("agentId") or "")
            if kind == "abort" and agent:
                aborts[attempt, agent].append(point)
                continue
            review_start = (
                kind == "subagent.started" and data.get("agentName") == REVIEWER
            )
            terminal = kind in (
                "subagent.failed",
                "subagent.completed",
                "subagent.cancelled",
            ) and data.get("agentName") in (None, REVIEWER)
            if not isinstance(call, str) or not call.strip():
                if review_start or terminal:
                    self.exclusions[point.source] = "missing reviewer call"
                continue
            review = (identity, attempt, "review", call)
            tool = (identity, attempt, "tool", call)
            if review_start:
                beginnings[review].append((point, "independent_review", agent))
            elif terminal:
                endings[review].append((point, kind, agent))
                if "durationMs" in data:
                    durations[point.source] = data["durationMs"]
            elif not agent and kind == "tool.execution_start":
                if category := tool_category(data):
                    beginnings[tool].append((point, category, agent))
                elif data.get("name") != "task":
                    self.exclusions[point.source] = "unclassified tool"
            elif not agent and kind == "tool.execution_complete":
                endings[tool].append((point, kind, agent))
                if data.get("success") is False:
                    endings[review].append((point, "failed tool", agent))

        self.cost[name] = None
        usage.sort()
        baseline = [sample for sample in usage if sample[0].at <= self.start]
        if baseline and usage[-1][0].at > self.start:
            samples = usage[len(baseline) - 1 :]
            if all(
                a[2] == b[2] and a[1] <= b[1] for a, b in itertools.pairwise(samples)
            ):
                self.cost[name] = dict(
                    nano_aiu_delta=samples[-1][1] - samples[0][1],
                    sources=[samples[0][0].source, samples[-1][0].source],
                )
            else:
                self.exclusions[name] = "usage counter or session reset"

        for key, terminals in endings.items():
            if key in beginnings:
                continue
            for point, kind, _ in terminals:
                if kind.startswith("subagent.") and point.at >= self.start:
                    self.exclusions[point.source] = "missing reviewer start"

        for key, starts in beginnings.items():
            first, category, reviewer = starts[0]
            if len(starts) != 1:
                self.exclusions[first.source] = "ambiguous start"
                continue
            if category == "independent_review":
                self.starts[first.source] = first
            ends = endings[key]
            native = [end for end in ends if end[1] != "failed tool"]
            if reviewer:
                abort = min(
                    (p for p in aborts[key[1], reviewer] if p.at >= first.at),
                    default=None,
                )
                if abort and all(abort.at <= end.at for end, _, _ in native or ends):
                    native = [(abort, "subagent.cancelled", reviewer)]
            if len(native or ends) != 1:
                self.exclusions[first.source] = "missing or ambiguous terminal"
                continue
            last, outcome, agent = (native or ends)[0]
            if reviewer and agent and reviewer != agent:
                self.exclusions[last.source] = "different reviewer"
                continue
            if last.source in durations:
                ms = durations[last.source]
                if not (
                    isinstance(ms, (int, float))
                    and not isinstance(ms, bool)
                    and ms >= 0
                    and abs(last.at - first.at - ms * 1000) < 1000
                ):
                    self.exclusions[last.source] = (
                        f"durationMs conflicts with timestamps from {first.source}"
                    )
                    continue
            self.add(category, first, last)
            if first.at <= last.at and outcome in (
                "subagent.failed",
                "subagent.cancelled",
                "failed tool",
            ):
                # Match the process observer's Session.attempt(), not its display label.
                token = f"{key[0]}:{key[3]}:{first.at / 1_000_000}"
                self.terminations[hashlib.sha256(token.encode()).hexdigest()[:16]] = (
                    last
                )

    def interruptions(self, args: argparse.Namespace) -> None:
        alerts: dict[str, Point] = {}
        exits: set[str] = set()
        if args.alerts:
            with args.alerts.open() as stream:
                for line, text in enumerate(stream, 1):
                    match = re.match(
                        rf"(\S+) #{self.issue} (Review interrupted|Paused or cancelled|Worker exited)"
                        r" .* · incident ([a-f0-9]{16})$",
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
                        if match[2] == "Worker exited":
                            exits.add(match[3])
                        observation = Point(observed, ref)
                        alerts[match[3]] = min(
                            alerts.get(match[3], observation), observation
                        )
        for incident in sorted(self.terminations.keys() | exits):
            stop = self.terminations.get(incident)
            alert = alerts.get(incident)
            if stop and stop.at < self.start and not alert:
                continue
            sources = [stop.source] if stop else []
            detection = recovery = None
            confirmed = False
            if alert and (not stop or alert.at >= stop.at):
                detection = alert.at - stop.at if stop else None
                sources.append(alert.source)
                starts = self.resumes if incident in exits else self.starts
                refs = [
                    ref
                    for key, _, ref in (item.partition("=") for item in args.recovery)
                    if key == incident
                ]
                if (
                    len(refs) == 1
                    and (retry := starts.get(refs[0]))
                    and retry.at >= alert.at
                ):
                    recovery = retry.at - alert.at
                    sources.append(retry.source)
                    if incident in args.avoidable:
                        confirmed = True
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
                    confirmed=confirmed,
                    termination_to_detection_us=detection,
                    detection_to_recovery_us=recovery,
                )
            )
        for key in alerts.keys() - self.terminations.keys() - exits:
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
    parser.add_argument("--ci-job", type=Path)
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
        if args.ci_job:
            report.ci_job(args.ci_job)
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
                producer="delivery_timing.v1",
                issue=report.issue,
                start=(EPOCH + report.start * MICROSECOND).isoformat(),
                end=(EPOCH + report.end * MICROSECOND).isoformat(),
                end_kind="finish" if args.finish is not None else "cutoff",
                **report.wall_time(),
                unplaced_sensors=report.unplaced,
                evidence=[asdict(span) for span in sorted(report.evidence)],
                incidents=report.incidents,
                recovery_interventions=len(
                    {
                        i["sources"][-1]
                        for i in report.incidents
                        if i["detection_to_recovery_us"] is not None
                    }
                )
                or None,
                review_rounds=report.rounds,
                actionable_failed_rounds=report.failed_rounds,
                verdict_sources=report.verdict_sources,
                first_pass_ci=report.first_pass,
                cost=report.cost or None,
                exclusions=report.exclusions,
            ),
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
