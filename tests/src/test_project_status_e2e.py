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

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "lifecycle" / "project_status"


def _gh(*args: str) -> str:
    result = subprocess.run(["gh", *args], check=False, capture_output=True, text=True)
    assert result.returncode == 0, result.stderr
    return result.stdout


def _is_json_object(value: object) -> TypeGuard[dict[str, object]]:
    return isinstance(value, dict) and all(isinstance(key, str) for key in value)


def _project_items(project_number: str, owner: str) -> list[dict[str, object]]:
    payload: object = json.loads(
        _gh(
            "project", "item-list", project_number, "--owner", owner, "--format", "json"
        )
    )
    if not _is_json_object(payload):
        raise AssertionError("GitHub returned an invalid project item response.")
    items = payload.get("items")
    if not isinstance(items, list) or not all(_is_json_object(item) for item in items):
        raise AssertionError("GitHub returned an invalid project item list.")
    return items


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
    blockers = json.loads(
        _gh("api", f"repos/{repository}/issues/{issue_number}/dependencies/blocked_by")
    )
    assert any(item["number"] == blocker_number for item in blockers)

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
        assert first_result["items"][0]["waits_for"] == [blocker_number]

        board_item = _wait_for_item(project_number, owner, issue["html_url"])
        content = board_item.get("content")
        waits_for = board_item.get("waits for")
        assert isinstance(content, dict) and content.get("title") == issue["title"]
        assert board_item.get("harness status") == "To do"
        assert isinstance(waits_for, str) and f"#{blocker_number}" in waits_for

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
