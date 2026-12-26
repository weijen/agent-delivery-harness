"""Opt-in real GitHub Projects test for a temporary private project."""

from __future__ import annotations

import json
import os
import re
import runpy
import subprocess
import sys
import time
from argparse import Namespace
from contextlib import ExitStack
from dataclasses import dataclass
from pathlib import Path
from typing import Any, TypeGuard
from uuid import uuid4

import pytest

from project_status_fixture import (
    _fake_environment,
    _fake_gh,
    _github_command,
    assert_card,
)

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "lifecycle" / "project_status"


def _gh(*args: str) -> str:
    result = subprocess.run(
        ["gh", *args], check=False, capture_output=True, text=True, timeout=30
    )
    assert result.returncode == 0, result.stderr
    return result.stdout


def _is_json_object(value: object) -> TypeGuard[dict[str, object]]:
    return isinstance(value, dict) and all(isinstance(key, str) for key in value)


def _project_items(project_number: str, owner: str) -> list[dict[str, object]]:
    retries = 2
    while True:
        payload: object = json.loads(
            _gh(
                "project",
                "item-list",
                project_number,
                "--owner",
                owner,
                "--format",
                "json",
                "--limit",
                "1",
            )
        )
        if not _is_json_object(payload):
            raise AssertionError("GitHub returned an invalid project item response.")
        items = payload.get("items")
        if not isinstance(items, list) or not all(
            _is_json_object(item) for item in items
        ):
            raise AssertionError("GitHub returned an invalid project item list.")
        total = payload.get("totalCount")
        if total == len(items):
            return items
        # The count can lag behind the last card's deletion.
        if items or total != 1 or not retries:
            raise AssertionError("Incomplete project item list.")
        retries -= 1
        time.sleep(2)


def _project_status_option(project_id: str, status: str) -> tuple[str, str]:
    payload = json.loads(
        _gh(
            "api",
            "graphql",
            "-f",
            f"id={project_id}",
            "-f",
            "query=query($id: ID!) { node(id: $id) { ... on ProjectV2 {"
            ' field(name: "Harness status") { ... on ProjectV2SingleSelectField'
            " { id options { id name } } } } } }",
        )
    )
    field = payload["data"]["node"]["field"]
    if not _is_json_object(field):
        raise AssertionError("The project has no Harness status field.")
    field_id = field.get("id")
    if not isinstance(field_id, str):
        raise AssertionError("The project has no Harness status field.")
    options = field.get("options")
    if not isinstance(options, list):
        raise AssertionError("The Harness status field has no options.")
    option = next(
        (
            item
            for item in options
            if _is_json_object(item) and item.get("name") == status
        ),
        None,
    )
    option_id = option.get("id") if option is not None else None
    if not isinstance(option_id, str):
        raise AssertionError(f"The Harness status field has no {status!r} option.")
    return field_id, option_id


def _wait_for_item(
    project_number: str, owner: str, issue_url: str
) -> dict[str, object]:
    deadline = time.monotonic() + 120
    items: list[dict[str, object]] = []
    while time.monotonic() < deadline:
        items = _project_items(project_number, owner)
        for item in items:
            content = item.get("content")
            if isinstance(content, dict) and content.get("url") == issue_url:
                return item
        time.sleep(2)
    raise AssertionError(
        f"Project item did not become visible: {json.dumps(items, sort_keys=True)}"
    )


def test_deleted_card_waits_for_complete_inventory(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    replies = iter(['{"items":[],"totalCount":1}', '{"items":[],"totalCount":0}'])

    def replay(args: list[str], **kwargs: object) -> subprocess.CompletedProcess[str]:
        return subprocess.CompletedProcess(args, 0, next(replies))

    monkeypatch.setattr(subprocess, "run", replay)
    monkeypatch.setattr(time, "sleep", lambda seconds: None)
    assert _project_items("7", "example") == []
    assert next(replies, None) is None

    replies = iter(['{"items":[],"totalCount":1}'] * 4)
    with pytest.raises(AssertionError, match="Incomplete project item list"):
        _project_items("7", "example")


@dataclass(frozen=True)
class Created:
    number: int
    id: int
    node: str
    title: str
    url: str


def remove_issue(repo: str, issue: Created) -> None:
    try:
        _gh(
            "api",
            "graphql",
            "-f",
            "query=mutation($id:ID!){deleteIssue(input:{issueId:$id}){clientMutationId}}",
            "-f",
            f"id={issue.node}",
        )
    except AssertionError as error:
        path = f"repos/{repo}/issues/{issue.number}"
        current = json.loads(_gh("api", path))
        assert current["node_id"] == issue.node and current["title"] == issue.title
        closed = json.loads(_gh("api", "-X", "PATCH", path, "-f", "state=closed"))
        assert closed["state"] == "closed"
        print(f"Deletion refused; closed test issue #{issue.number}: {error}")


def create_issues(repo: str, cleanup: ExitStack) -> list[Created]:
    assert re.fullmatch(r"[\w-]+/[\w.-]+", repo)
    metadata = json.loads(_gh("api", f"repos/{repo}"))
    assert metadata["full_name"] == repo and metadata["private"] is True
    assert metadata["permissions"]["admin"] is True and metadata["has_issues"] is True
    marker = f"[board-test-{uuid4().hex[:12]}]"
    issues = []
    for name in ("Parent", "First", "Second", "Batch", "Single"):
        title = f"{marker} {name}"
        labels = ["status:todo"] + (["batch"] if name == "Batch" else [])
        data = json.loads(
            _gh(
                "api",
                f"repos/{repo}/issues",
                "-f",
                f"title={title}",
                *(arg for label in labels for arg in ("-f", f"labels[]={label}")),
            )
        )
        issue = Created(
            data["number"], data["id"], data["node_id"], title, data["html_url"]
        )
        assert (
            data["title"] == title
            and issue.url == f"https://github.com/{repo}/issues/{issue.number}"
        )
        assert (
            type(issue.number) is int
            and issue.number > 0
            and isinstance(issue.node, str)
            and issue.node
        )
        cleanup.callback(remove_issue, repo, issue)
        assert {label["name"] for label in data["labels"]} == set(labels)
        issues.append(issue)
    parent, first, second, _, _ = issues
    for child in (first, second):
        _gh(
            "api",
            f"repos/{repo}/issues/{parent.number}/sub_issues",
            "-F",
            f"sub_issue_id={child.id}",
        )
    _gh(
        "api",
        f"repos/{repo}/issues/{first.number}/dependencies/blocked_by",
        "-F",
        f"issue_id={second.id}",
    )
    return issues


def test_partial_setup_cleans_only_created_issues(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    repo = "example/maps"
    deleted = []

    def fake(*args: str) -> str:
        if args[1] == "graphql":
            deleted.append(args[-1])
            return "{}"
        if args[1].endswith("/issues"):
            title = args[3].removeprefix("title=")
            if title.endswith(" First"):
                raise AssertionError("creation denied")
            return json.dumps(
                dict(
                    title=title,
                    number=42,
                    id=55,
                    node_id="owned",
                    html_url=f"https://github.com/{repo}/issues/42",
                    labels=[{"name": "status:todo"}],
                )
            )
        return json.dumps(
            dict(
                full_name=repo,
                private=True,
                permissions={"admin": True},
                has_issues=True,
            )
        )

    monkeypatch.setattr(sys.modules[__name__], "_gh", fake)
    with pytest.raises(AssertionError, match="creation denied"), ExitStack() as stack:
        create_issues(repo, stack)
    assert deleted == ["id=owned"]


def optional_board(
    target: str,
    repo: str,
    project: str,
    root: Path,
) -> Any:
    core = runpy.run_path(str(SCRIPT))["core"]
    module = core["adapter"](target)
    args = Namespace(repo=repo, project=project, state_dir=root, apply=False)
    if target == "azure":
        args.type = os.environ["PROJECT_STATUS_TYPE"]
        args.confirm_map = None
        board = module.Boards(args, os.environ["ADO_TOKEN"])
    else:
        args.sample = os.environ["PROJECT_STATUS_SAMPLE"]
        board = module.JiraTranslator(args)
    return board


def remove_cards(
    target: str, repo: str, project: str, root: Path, issues: list[Created]
) -> None:
    # Only IDs recorded by this run, in a new pytest directory, are eligible.
    if not any(root.glob("*.json")):
        return
    board = optional_board(target, repo, project, root)
    ids = board.ids if target == "azure" else board.items
    with ExitStack() as pending:
        for issue in issues:
            if issue.url not in ids:
                continue
            pending.callback(remove_card, target, board, ids[issue.url], issue)


def remove_card(target: str, board: Any, key: int | str, issue: Created) -> None:
    if target == "azure":
        item = board.read([key])[key]
        assert item.fields["System.Title"].endswith(f"] {issue.title}")
        assert any(
            link["rel"] == "Hyperlink" and link["url"] == issue.url
            for link in item.links
        )
        board.request("DELETE", f"workitems/{key}")
    else:
        fields = board.read(key)
        assert fields["summary"] == issue.title
        assert fields["description"]["content"][0]["content"][0]["text"] == issue.url
        board.request("DELETE", f"issue/{key}")


def verify_optional(target: str, board: Any, rows: list[dict[str, Any]]) -> None:
    ids = board.ids if target == "azure" else board.items
    for row in rows:
        key = ids[row["url"]]
        parent = ids[row["parent"]] if row["parent"] else None
        blockers = {
            ids[f"{row['url'].rsplit('/', 1)[0]}/{n}"] for n in row["waits_for"]
        }
        if target == "azure":
            item = board.read([key])[key]
            assert item.fields["System.Title"] == f"[{row['status']}] {row['title']}"
            assert item.fields["System.State"] == board.mapping[row["status"]]
            assert any(
                link["rel"] == "Hyperlink" and link["url"] == row["url"]
                for link in item.links
            )
            for kind, expected in (
                ("Hierarchy", {parent} if parent else set()),
                ("Dependency", blockers),
            ):
                assert {
                    int(link["url"].rsplit("/", 1)[1])
                    for link in item.links
                    if link["rel"] == f"System.LinkTypes.{kind}-Reverse"
                } == expected
        else:
            fields = board.read(key)
            assert fields["summary"] == row["title"]
            assert fields["status"]["name"] == board.mapping[row["status"]]
            assert (fields.get("parent") or {}).get("id") == parent
            assert set(board.blockers(fields)) == blockers
            assert (
                fields["description"]["content"][0]["content"][0]["text"] == row["url"]
            )


def wait_for_cards(
    project: str,
    owner: str,
    urls: set[str],
    rows: list[dict[str, Any]],
    deadline: float,
) -> None:
    # The item index and field values can lag successful writes independently.
    while time.monotonic() < deadline:
        data = json.loads(
            _gh(
                "project",
                "item-list",
                project,
                "--owner",
                owner,
                "--format",
                "json",
                "--limit",
                str(len(urls)),
            )
        )
        cards = {card["content"]["url"]: card for card in data["items"]}
        if (
            set(cards) == urls
            and data["totalCount"] == len(urls)
            and all(
                cards[row["url"]].get("harness status") == row["status"] for row in rows
            )
        ):
            for row in rows:
                assert_card(cards[row["url"]], row)
            assert time.monotonic() <= deadline, "Board read exceeded deadline"
            return
        time.sleep(2)
    raise AssertionError("Board inventory or status incomplete at deadline")


def test_board_waits_for_parent_and_status(monkeypatch: pytest.MonkeyPatch) -> None:
    expected = dict(
        number=1,
        title="Parent",
        url="local/1",
        status="In progress",
        parent="",
        pull_request="",
        waits_for=[],
    )
    card = {
        "content": {"url": "local/1", "title": "Parent"},
        "harness status": "In progress",
    }
    replies = iter([[], [{**card, "harness status": "To do"}], [card]])

    def replay(*args: str) -> str:
        assert args[:2] == ("project", "item-list")
        return json.dumps({"items": next(replies), "totalCount": 1})

    monkeypatch.setattr(sys.modules[__name__], "_gh", replay)
    monkeypatch.setattr(time, "sleep", lambda seconds: None)
    wait_for_cards("7", "example", {"local/1"}, [expected], time.monotonic() + 120)
    assert next(replies, None) is None
    with pytest.raises(AssertionError, match="deadline"):
        wait_for_cards("7", "example", {"local/1"}, [expected], time.monotonic() - 1)


def journey(
    root: Path,
    repo: str,
    issues: list[Created],
    target: str,
    project: str,
    cleanup: ExitStack,
) -> None:
    owner = repo.split("/")[0]
    parent, first, second, batch, single = issues
    if target != "github":
        cleanup.callback(remove_cards, target, repo, project, root, issues)
    command = [
        sys.executable,
        str(SCRIPT),
        "sync",
        "--repo",
        repo,
        "--allow-private-repo",
        "--state-dir",
        str(root),
        "--format",
        "json",
    ]
    snapshot = root / "journey.json"

    def sync(selected: list[Created], tool: str, *options: str) -> list[dict[str, Any]]:
        args = [
            *command,
            "--tool",
            tool,
            "--owner",
            owner,
            "--project",
            project,
            "--file",
            str(snapshot),
            *options,
        ]
        for issue in selected:
            args.extend(["--issue", str(issue.number)])
        result = subprocess.run(
            args, check=True, text=True, stdout=subprocess.PIPE, timeout=180
        )
        rows: list[dict[str, Any]] = json.loads(result.stdout)["items"]
        assert [row["url"] for row in rows] == [i.url for i in selected]
        return rows

    def publish(selected: list[Created], status: str, deadline: float) -> None:
        if target == "github":
            rows = sync(selected, target)
            wait_for_cards(
                project, owner, {issue.url for issue in issues}, rows, deadline
            )
        else:
            if target == "azure":
                kind = os.environ["PROJECT_STATUS_TYPE"]
                sync(
                    selected,
                    target,
                    "--type",
                    kind,
                    "--confirm-map",
                    os.environ["PROJECT_STATUS_CONFIRMED_MAP"],
                )
                rows = sync(selected, target, "--type", kind, "--apply")
            else:
                rows = []
                for issue in selected:
                    sample = os.environ[
                        "PROJECT_STATUS_CHILD_SAMPLE"
                        if issue in (first, second)
                        else "PROJECT_STATUS_SAMPLE"
                    ]
                    sync([issue], target, "--sample", sample)
                    rows.extend(sync([issue], target, "--sample", sample, "--apply"))
            verify_optional(target, optional_board(target, repo, project, root), rows)
        assert all(row["status"] == status for row in rows)
        if len(selected) > 1:
            assert [r["parent"] for r in rows] == ["", "", parent.url, parent.url, ""]
            assert [r["waits_for"] for r in rows] == [[], [], [], [second.number], []]

    publish([parent, batch, second, first, single], "To do", time.monotonic() + 120)
    start = time.monotonic()
    _gh(
        "api",
        "-X",
        "PATCH",
        f"repos/{repo}/issues/{single.number}",
        "-f",
        "labels[]=status:in-progress",
    )
    publish([single], "In progress", start + 120)
    elapsed = time.monotonic() - start
    assert elapsed <= 120
    print(f"{target}: five cards, two children; status observed in {elapsed:.1f}s")

    sync(issues, "text-file")
    check_loop(snapshot, first.number, second.number)


def check_loop(snapshot: Path, first: int, second: int) -> None:
    # GitHub refuses circular dependencies (422). Keep the observed edge
    # and add only the reverse edge to a separate local report fixture.
    data = json.loads(snapshot.read_text())
    rows = {row["number"]: row for row in data["items"]}
    assert rows[first]["waits_for"] == [second] and not rows[second]["waits_for"]
    rows[second]["waits_for"] = [first]
    root = snapshot.parent
    fixture = root / "cycle.json"
    fixture.write_text(json.dumps(data))
    config = root / "projects.json"
    config.write_text(json.dumps({"Trial": {"file": fixture.name}}))
    subprocess.run(
        [sys.executable, str(SCRIPT.with_name("status_report")), str(config)],
        check=True,
    )
    graph = (root / "status.mmd").read_text()
    for child in (first, second):
        assert f"Dependency loop · #{child}" in graph
    print(
        "Local snapshot: reported both members of the dependency loop (synthetic reverse edge)"
    )


def test_loop_fixture_preserves_one_way_source(tmp_path: Path) -> None:
    snapshot = tmp_path / "source.json"
    items = [
        dict(
            number=n, title=f"Part {n}", status="To do", waits_for=[2] if n == 1 else []
        )
        for n in (1, 2)
    ]
    snapshot.write_text(
        json.dumps({"managed_by": "agent-delivery-harness", "items": items})
    )
    check_loop(snapshot, 1, 2)
    assert json.loads(snapshot.read_text())["items"] == items


@pytest.mark.parametrize("target", ["azure", "jira"])
def test_optional_readback_and_cleanup(target: str) -> None:
    from unittest.mock import Mock

    issue = Created(42, 1, "owned", "Trial", "example/issues/42")
    board = Mock()
    board.ids = board.items = {issue.url: 7}
    board.mapping = {"To do": "New"}
    if target == "azure":
        board.read.return_value = {
            7: Namespace(
                fields={"System.Title": "[To do] Trial", "System.State": "New"},
                links=[{"rel": "Hyperlink", "url": issue.url}],
            )
        }
        route = "workitems/7"
    else:
        board.read.return_value = {
            "summary": issue.title,
            "status": {"name": "New"},
            "description": {"content": [{"content": [{"text": issue.url}]}]},
        }
        board.blockers.return_value = {}
        route = "issue/7"
    row = dict(
        url=issue.url, status="To do", title=issue.title, parent="", waits_for=[]
    )
    verify_optional(target, board, [row])
    with pytest.raises(AssertionError):
        remove_card(target, board, 7, Created(42, 1, "other", "Different", issue.url))
    board.request.assert_not_called()
    remove_card(target, board, 7, issue)
    board.request.assert_called_once_with("DELETE", route)


@pytest.mark.skipif(
    os.environ.get("PROJECT_STATUS_E2E") != "1"
    or not os.environ.get("PROJECT_STATUS_LIVE_TARGET"),
    reason="use the opt-in live board wrapper",
)
def test_real_issue_sync_shows_status_and_blocker_idempotently(tmp_path: Path) -> None:
    repository = os.environ["PROJECT_STATUS_REPOSITORY"]
    target = os.environ["PROJECT_STATUS_LIVE_TARGET"]
    assert target in ("github", "azure", "jira")
    assert __debug__
    if target != "github":
        site = os.environ["ADO_ORGANIZATION" if target == "azure" else "JIRA_HOST"]
        assert (
            os.environ["PROJECT_STATUS_TEMPORARY_PROJECT"]
            == f"{site}/{os.environ['PROJECT_STATUS_PROJECT']}"
        )
    with ExitStack() as cleanup:
        issues = create_issues(repository, cleanup)
        if target == "github":
            github_journey(tmp_path, repository, issues)
        else:
            journey(
                tmp_path,
                repository,
                issues,
                target,
                os.environ["PROJECT_STATUS_PROJECT"],
                cleanup,
            )
    print(f"{target}: cleaned up temporary board fixtures")


def github_journey(tmp_path: Path, repository: str, issues: list[Created]) -> None:
    issue_number, blocker_number = issues[1].number, issues[2].number
    owner = repository.split("/", maxsplit=1)[0]

    issue = json.loads(_gh("api", f"repos/{repository}/issues/{issue_number}"))
    path = f"repos/{repository}/issues/{issue_number}"
    blockers = [
        b
        for page in json.loads(
            _gh("api", f"{path}/dependencies/blocked_by", "--paginate", "--slurp")
        )
        for b in page
    ]
    assert [item["number"] for item in blockers] == [blocker_number]
    assert blockers[0]["state"] in ("open", "closed")
    active = [blocker_number] if blockers[0]["state"] == "open" else []
    parent = json.loads(_gh("api", f"repos/{repository}/issues/{issue_number}/parent"))
    timeline = [
        event
        for page in json.loads(
            _gh("api", f"{path}/timeline?per_page=100", "--paginate", "--slurp")
        )
        for event in page
    ]
    pull_requests = [
        event["source"]["issue"]["pull_request"]["html_url"]
        for event in timeline
        if event["event"] == "cross-referenced"
        and "pull_request" in event["source"]["issue"]
    ]
    pull_request_url = pull_requests[-1] if pull_requests else ""

    project = json.loads(
        _gh(
            "project",
            "create",
            "--owner",
            owner,
            "--title",
            f"Harness sync test {uuid4()}",
            "--format",
            "json",
        )
    )
    project_number = str(project["number"])
    project_id = project["id"]
    assert isinstance(project_id, str)

    try:
        assert project["public"] is False

        sync_args = [
            sys.executable,
            str(SCRIPT),
            "sync",
            "--allow-private-repo",
            "--tool",
            "github",
            "--owner",
            owner,
            "--repo",
            repository,
            "--project",
            project_number,
            "--state-dir",
            str(tmp_path),
            "--issue",
            str(issue_number),
            "--format",
            "json",
        ]
        first = subprocess.run(sync_args, check=False, capture_output=True, text=True)
        assert first.returncode == 0, first.stderr
        first_result = json.loads(first.stdout)
        assert first_result["changed"] > 0
        assert first_result["items"][0]["url"] == issue["html_url"]
        assert first_result["items"][0]["status"] == "To do"
        assert first_result["items"][0]["waits_for"] == active

        board_item = _wait_for_item(project_number, owner, issue["html_url"])
        content = board_item.get("content")
        waits_for = board_item.get("waits for")
        assert isinstance(content, dict) and content.get("title") == issue["title"]
        assert board_item.get("harness status") == "To do"
        if active:
            assert isinstance(waits_for, str) and f"#{blocker_number}" in waits_for
        else:
            assert waits_for in (None, "")
        assert board_item.get("parent") == parent["html_url"]
        assert board_item.get("pull request", "") == pull_request_url

        item_id = board_item.get("id")
        assert isinstance(item_id, str)
        status_field_id, done_option_id = _project_status_option(project_id, "Done")
        _gh(
            "project",
            "item-edit",
            "--id",
            item_id,
            "--project-id",
            project_id,
            "--field-id",
            status_field_id,
            "--single-select-option-id",
            done_option_id,
        )
        repaired = subprocess.run(
            sync_args, check=False, capture_output=True, text=True
        )
        assert repaired.returncode == 0, repaired.stderr
        assert json.loads(repaired.stdout)["changed"] > 0
        board_item = _wait_for_item(project_number, owner, issue["html_url"])
        assert board_item.get("harness status") == "To do"

        _gh(
            "api",
            "graphql",
            "-f",
            "query=mutation($projectId:ID!,$itemId:ID!){deleteProjectV2Item(input:{projectId:$projectId,itemId:$itemId}){deletedItemId}}",
            "-F",
            f"projectId={project_id}",
            "-F",
            f"itemId={item_id}",
        )
        assert not any(
            isinstance(content := item.get("content"), dict)
            and content.get("url") == issue["html_url"]
            for item in _project_items(project_number, owner)
        )
        removed_id = board_item.get("id")
        restored = subprocess.run(
            sync_args, check=False, capture_output=True, text=True
        )
        assert restored.returncode == 0, restored.stderr
        assert json.loads(restored.stdout)["changed"] > 0
        board_item = _wait_for_item(project_number, owner, issue["html_url"])
        assert board_item.get("id") != removed_id
        assert board_item.get("harness status") == "To do"

        text_file = tmp_path / "status.json"
        text_sync = subprocess.run(
            [
                sys.executable,
                str(SCRIPT),
                "sync",
                "--allow-private-repo",
                "--tool",
                "text-file",
                "--repo",
                repository,
                "--file",
                str(text_file),
                "--issue",
                str(issue_number),
                "--format",
                "json",
            ],
            check=False,
            capture_output=True,
            text=True,
        )
        assert text_sync.returncode == 0, text_sync.stderr
        text_item = json.loads(text_file.read_text())["items"][0]
        assert text_item["title"] == content["title"]
        assert text_item["url"] == issue["html_url"]
        assert text_item["status"] == board_item.get("harness status")
        assert text_item["waits_for"] == active
        assert text_item.pop("completed_prerequisites", []) == (
            [] if active else [blocker_number]
        )
        assert text_item["parent"] == board_item.get("parent")
        assert text_item["pull_request"] == board_item.get("pull request", "")
        assert_card(board_item, text_item)

        # Replay only the view's public fields, never raw issues or remote IDs.
        source = {key: issue[key] for key in ("number", "title", "html_url", "state")}
        source["labels"] = [
            {"name": label["name"]}
            for label in issue["labels"]
            if label["name"].startswith("status:")
        ]
        source["parent"] = {"html_url": parent["html_url"]}
        if pull_request_url:
            source["pull_request"] = {"html_url": pull_request_url}
        links = [{k: b[k] for k in ("number", "html_url", "state")} for b in blockers]
        env = _fake_environment(tmp_path, _fake_gh(tmp_path, source, links))
        replay = _github_command(tmp_path)
        replay[-1] = str(issue_number)
        replay.extend(["--format", "json"])
        subprocess.run(replay, check=True, capture_output=True, env=env)
        state_file = Path(env["BOARD_STATE"])
        state = json.loads(state_file.read_text())
        simulated = state["items"][0]
        assert_card(simulated, text_item)
        recorded = {key: board_item[key] for key in simulated["fields"]}
        assert recorded == simulated["fields"]
        state["items"] = [
            {"id": simulated["id"], "content": simulated["content"], **recorded}
        ]
        state_file.write_text(json.dumps(state))
        repeated = subprocess.run(replay, check=True, capture_output=True, env=env)
        assert json.loads(repeated.stdout)["changed"] == 0

        second = subprocess.run(sync_args, check=False, capture_output=True, text=True)
        assert second.returncode == 0, second.stderr
        assert json.loads(second.stdout)["changed"] == 0
        assert _wait_for_item(project_number, owner, issue["html_url"]) == board_item
        with ExitStack() as cleanup:
            journey(tmp_path, repository, issues, "github", project_number, cleanup)
    finally:
        _gh(
            "api",
            "graphql",
            "-f",
            "query=mutation($id:ID!){deleteProjectV2(input:{projectId:$id}){projectV2{id}}}",
            "-F",
            f"id={project_id}",
        )
