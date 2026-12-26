"""Opt-in real GitHub Projects test for a temporary private project."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import time
from pathlib import Path
from typing import TypeGuard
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
    result = subprocess.run(["gh", *args], check=False, capture_output=True, text=True)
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


@pytest.mark.skipif(
    os.environ.get("PROJECT_STATUS_E2E") != "1",
    reason="set PROJECT_STATUS_E2E=1 to create and delete a temporary private project",
)
def test_real_issue_sync_shows_status_and_blocker_idempotently(tmp_path: Path) -> None:
    repository = os.environ["PROJECT_STATUS_REPOSITORY"]
    issue_number = int(os.environ["PROJECT_STATUS_E2E_ISSUE"])
    blocker_number = int(os.environ["PROJECT_STATUS_E2E_BLOCKER"])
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
    finally:
        _gh(
            "api",
            "graphql",
            "-f",
            "query=mutation($id:ID!){deleteProjectV2(input:{projectId:$id}){projectV2{id}}}",
            "-F",
            f"id={project_id}",
        )
