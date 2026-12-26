"""Collect GitHub history once and replay a local recap without network access."""

from __future__ import annotations

import argparse
import json
import subprocess
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Iterator

UNKNOWN = "not recorded"
STATUSES = {
    "todo": "To do",
    "in-progress": "In progress",
    "in-review": "In review",
    "blocked": "Blocked",
    "done": "Done",
}
PAGE = "pageInfo { hasNextPage endCursor }"
TIMELINE = """
timelineItems(first:50, after:CURSOR, itemTypes:[
 LABELED_EVENT UNLABELED_EVENT CLOSED_EVENT REOPENED_EVENT
 BLOCKED_BY_ADDED_EVENT BLOCKED_BY_REMOVED_EVENT
 PARENT_ISSUE_ADDED_EVENT PARENT_ISSUE_REMOVED_EVENT
]) {
 pageInfo { hasNextPage endCursor }
 nodes {
  __typename
  ... on LabeledEvent { createdAt label { name } }
  ... on UnlabeledEvent { createdAt label { name } }
  ... on ClosedEvent { createdAt closer { __typename ... on PullRequest { number repository { nameWithOwner } } } }
  ... on ReopenedEvent { createdAt }
  ... on BlockedByAddedEvent { createdAt blockingIssue { number repository { nameWithOwner } } }
  ... on BlockedByRemovedEvent { createdAt blockingIssue { number repository { nameWithOwner } } }
  ... on ParentIssueAddedEvent { createdAt parent { number repository { nameWithOwner } } }
  ... on ParentIssueRemovedEvent { createdAt parent { number repository { nameWithOwner } } }
 }
}
"""


@dataclass(frozen=True)
class Event:
    at: str
    subject: str
    kind: str
    value: str = ""


def utc(value: str) -> str:
    instant = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if instant.tzinfo is None or instant.microsecond:
        raise ValueError("Use whole seconds with a time zone")
    return instant.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def query(text: str, **variables: str) -> dict[str, Any]:
    args = ["gh", "api", "graphql", "-f", "query=" + text]
    for key, value in variables.items():
        args.extend(["-f", f"{key}={value}"])
    response = json.loads(subprocess.check_output(args, timeout=90))
    data = response.get("data")
    if response.get("errors") or not isinstance(data, dict):
        raise ValueError("Incomplete GitHub response")
    return data


def pages(
    repo: str,
    field: str,
    selection: str,
    *,
    issue: str = "",
    first: dict[str, Any] | None = None,
) -> Iterator[dict[str, Any]]:
    owner, name = repo.split("/")
    cursor = ""
    while True:
        if first is not None:
            source, first = first, None
        elif issue:
            source = query(
                "query($id:ID!,$cursor:String){node(id:$id){... on Issue {"
                + TIMELINE.replace("CURSOR", "$cursor")
                + "}}}",
                id=issue,
                cursor=cursor,
            )["node"]
        else:
            source = query(
                "query($owner:String!,$name:String!,$cursor:String){repository(owner:$owner,name:$name){"
                + selection
                + "}}",
                owner=owner,
                name=name,
                **({"cursor": cursor} if cursor else {}),
            )["repository"]
        if not source or not isinstance(source.get(field), dict):
            raise ValueError(f"{repo}: missing {field} evidence")
        connection = source[field]
        for node in connection["nodes"]:
            if not isinstance(node, dict):
                raise ValueError(f"{repo}: unavailable {field} entry")
            yield node
        info = connection["pageInfo"]
        if info["hasNextPage"] is False:
            return
        if not info["endCursor"] or info["endCursor"] == cursor:
            raise ValueError(f"{repo}: incomplete {field} pagination")
        cursor = info["endCursor"]


def identity(repo: str, number: int) -> str:
    if not repo or type(number) is not int or number < 1:
        raise ValueError("Missing GitHub identity")
    return f"{repo.lower()}#{number}"


def reference(node: dict[str, Any]) -> str:
    return identity(node["repository"]["nameWithOwner"], node["number"])


def collect(repo: str, start: str, end: str, names: dict[str, str]) -> Iterator[Event]:
    issues = "issues(first:25,after:$cursor){" + PAGE + " nodes { id number createdAt "
    for row in pages(
        repo, "issues", issues + TIMELINE.replace("CURSOR", "null") + "}}"
    ):
        created = utc(row["createdAt"])
        if created > end:
            continue
        key = identity(repo, row["number"])
        yield Event(created, key, "Created", names.get(key, ""))
        for change in pages(repo, "timelineItems", "", issue=row["id"], first=row):
            when = utc(change["createdAt"])
            if when > end:
                continue
            kind = change["__typename"].removesuffix("Event")
            value = ""
            if kind in ("Labeled", "Unlabeled"):
                label = change["label"]["name"]
                if not label.startswith("status:"):
                    continue
                value = label[7:]
            elif kind.startswith("BlockedBy"):
                value = reference(change["blockingIssue"])
            elif kind.startswith("ParentIssue"):
                value = reference(change["parent"])
            elif kind == "Closed" and (closer := change["closer"]):
                if closer["__typename"] == "PullRequest":
                    value = reference(closer)
            yield Event(when, key, kind, value)

    pulls = (
        "pullRequests(states:MERGED,first:100,after:$cursor){"
        + PAGE
        + " nodes{number mergedAt}}"
    )
    for pr in pages(repo, "pullRequests", pulls):
        if start <= (when := utc(pr["mergedAt"])) <= end:
            yield Event(when, identity(repo, pr["number"]), "Merged")
    releases = (
        "releases(first:100,after:$cursor){"
        + PAGE
        + " nodes{tagName publishedAt isDraft}}"
    )
    for release in pages(repo, "releases", releases):
        if (
            not release["isDraft"]
            and start <= (when := utc(release["publishedAt"])) <= end
        ):
            if not isinstance(release["tagName"], str) or not release["tagName"]:
                raise ValueError("Missing release tag")
            yield Event(when, repo, "Released", release["tagName"])


def snapshot(history: dict[str, Any], at: str) -> dict[str, Any]:
    """Apply timeline events in GitHub order, retaining pre-window state but not counts."""
    start = history["start"]
    if not start <= at <= history["end"]:
        raise ValueError("Replay time is outside the collected interval")
    issues: dict[str, dict[str, Any]] = {}
    labels: dict[str, set[str]] = {}
    finished: set[str] = set()
    merges, releases = [], []
    new = 0
    for raw in history["events"]:
        event = Event(**raw)
        if event.at > at:
            break
        key, kind, value = event.subject, event.kind, event.value
        if kind == "Merged":
            merges.append(raw)
        elif kind == "Released":
            releases.append(raw)
        elif kind == "Created":
            new += int(event.at >= start)
            labels[key] = set()
            issues[key] = dict(
                title=value,
                status=UNKNOWN,
                closed=False,
                parent="",
                blockers=[],
                pull_request="",
            )
        else:
            item = issues[key]
            if kind == "Labeled":
                labels[key].add(value)
            elif kind == "Unlabeled":
                labels[key].remove(value)
            elif kind in ("Closed", "Reopened"):
                item.update(closed=kind == "Closed", pull_request=value)
            elif kind == "BlockedByAdded":
                item["blockers"].append(value)
            elif kind == "BlockedByRemoved":
                item["blockers"].remove(value)
            elif kind == "ParentIssueAdded":
                item["parent"] = value
            elif kind == "ParentIssueRemoved":
                item["parent"] = ""
            else:
                raise ValueError(f"Unknown event {kind}")
            status = (
                STATUSES.get(next(iter(labels[key])), UNKNOWN)
                if len(labels[key]) == 1
                else UNKNOWN
            )
            if item["closed"]:
                status = "Done"
            if event.at >= start and status == "Done" and item["status"] != "Done":
                finished.add(key)
            item["status"] = status
    return dict(
        at=at,
        issues=issues,
        new=new,
        finished=len(finished),
        merges=merges,
        releases=releases,
        help=history["help"],
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", action="append", type=str.lower)
    parser.add_argument("--start")
    parser.add_argument("--end")
    parser.add_argument(
        "--name", action="append", default=[], metavar="OWNER/REPO#N=SAFE_TITLE"
    )
    parser.add_argument("--human", type=int)
    parser.add_argument("--coordinator", type=int)
    parser.add_argument("--history", type=Path)
    parser.add_argument("--at")
    args = parser.parse_args()
    try:
        if args.history:
            history = json.loads(args.history.read_text(encoding="utf-8"))
            output = snapshot(history, utc(args.at or history["end"]))
        else:
            if not args.repo or not args.start or not args.end:
                parser.error("Provide --repo, --start and --end or --history")
            start, end = utc(args.start), utc(args.end)
            if start > end or len(set(args.repo)) != len(args.repo):
                parser.error("Expected ordered bounds and distinct repositories")
            help_counts = {}
            for role in ("human", "coordinator"):
                count = getattr(args, role)
                if count is not None and count < 0:
                    parser.error("Help counts cannot be negative")
                help_counts[role] = UNKNOWN if count is None else count
            names = {
                k.lower(): v for k, v in (pair.split("=", 1) for pair in args.name)
            }
            events = [e for repo in args.repo for e in collect(repo, start, end, names)]
            events.sort(key=lambda event: event.at)
            output = dict(
                producer="day_history/v1",
                repos=args.repo,
                start=start,
                end=end,
                help=help_counts,
                events=[asdict(e) for e in events],
            )
            snapshot(output, end)
        print(json.dumps(output, ensure_ascii=False))
    except (
        OSError,
        subprocess.SubprocessError,
        ValueError,
        TypeError,
        KeyError,
        AttributeError,
    ) as exc:
        parser.error(f"Cannot reconstruct history: {exc}")


if __name__ == "__main__":
    main()
