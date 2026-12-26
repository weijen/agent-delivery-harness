"""Shared translator contract tests using a simulated GitHub API."""

from __future__ import annotations

import json
import os
import runpy
import shutil
import subprocess
import sys
from argparse import Namespace
from pathlib import Path

import pytest
from azure_fixture import PROCESSES, azure_command, confirmed, observed
from jira_fixture import RELATIONS, jira_command, jira_observation, seed_relations

from project_status_fixture import (
    assert_card,
    _fake_environment,
    _fake_gh,
    _github_command,
)

ROOT = Path(__file__).resolve().parents[2]
TOOLS = ["github", "text-file", "standard", "custom", *PROCESSES]
SCRIPT = ROOT / "scripts" / "lifecycle" / "project_status"
CLOCK = str(Path(__file__).with_name("status_clock.py"))


def install_pebble(tmp_path: Path) -> Path:
    root = tmp_path / "tools"
    shutil.copytree(SCRIPT.parent, root)
    boards = root / "boards"
    boards.mkdir(exist_ok=True)
    shutil.copy(Path(__file__).parent / "fixtures/boards/pebble", boards)
    return root


def test_project_auto_enrols_children_when_parent_added(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    core = runpy.run_path(str(SCRIPT))["core"]
    adapter = core["adapter"]("github")
    parent = core["Issue"](1, "Parent", "local/1", "To do", ())
    child = core["Issue"](2, "Child", "local/2", "To do", (), parent.url)
    enrolled: set[str] = set()

    class Project:
        def sync(self, issue: object) -> int:
            url = getattr(issue, "url")
            assert url not in enrolled, "unowned automatic card"
            enrolled.add(url)
            if url == parent.url:
                enrolled.add(child.url)
            return 1

    monkeypatch.setitem(
        adapter.write.__globals__, "GitHubProjectsTranslator", lambda *args: Project()
    )
    args = Namespace(owner="example", project="7", state_dir=tmp_path)
    assert adapter.write(args, [parent, child]) == 2


def test_drop_in_reader_to_snapshot(tmp_path: Path) -> None:
    root = install_pebble(tmp_path)
    expected = {
        "number": 41,
        "title": "Map",
        "url": "local/41",
        "status": "In progress",
        "waits_for": [40],
        "parent": "local/39",
        "pull_request": "",
    }
    repo = tmp_path / "input"
    repo.write_text(json.dumps(expected))
    config = tmp_path / "projects.json"
    config.write_text(
        json.dumps(
            {
                "Maps": {
                    "source": "pebble",
                    "repo": str(repo),
                    "issues": [41],
                    "file": "map",
                }
            }
        )
    )
    subprocess.run(
        [sys.executable, str(root / "status_report"), str(config)], check=True
    )
    assert json.loads((tmp_path / "map").read_text())["items"] == [expected]
    assert "Map" in (tmp_path / "status.html").read_text()


@pytest.mark.parametrize("key", ["harness status", "parent", "pull request"])
def test_contract_rejects_corrupted_board_values(key: str) -> None:
    expected = {
        "number": 41,
        "title": "Example",
        "url": "example/issues/41",
        "status": "To do",
        "waits_for": [40],
        "parent": "example/issues/39",
        "pull_request": "example/pull/42",
    }
    card: dict[str, object] = {
        "content": {"title": "Example", "url": "example/issues/41"},
        "harness status": "To do",
        "waits for": "#40 example/issues/40",
        "parent": "example/issues/39",
        "pull request": "example/pull/42",
    }
    assert_card(card, expected)
    card[key] = "Done" if key == "harness status" else ""
    with pytest.raises(AssertionError):
        assert_card(card, expected)


def test_text_file_translator_writes_normalized_issue_idempotently(
    tmp_path: Path,
) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:in-progress"}],
        "parent": {
            "number": 39,
            "title": "Coordinate example migration",
            "html_url": "https://github.com/example/project/issues/39",
        },
        "pull_request": {
            "html_url": "https://github.com/example/project/pull/42",
        },
    }
    blockers = [
        {
            "number": 40,
            "title": "Approve example design",
            "html_url": "https://github.com/example/project/issues/40",
        }
    ]
    fake_bin = _fake_gh(tmp_path, issue, blockers)
    board_file = tmp_path / "status.json"
    env = os.environ.copy()
    env["PATH"] = f"{fake_bin}{os.pathsep}{env['PATH']}"
    env["ISSUE_FILE"] = str(tmp_path / "issue.json")
    env["BLOCKERS_FILE"] = str(tmp_path / "blockers.json")
    env["PARENT_FILE"] = str(tmp_path / "parent.json")
    env["TIMELINE_FILE"] = str(tmp_path / "timeline.json")
    env["BOARD_STATE"] = str(tmp_path / "board.json")
    command = [
        sys.executable,
        str(SCRIPT),
        "sync",
        "--tool",
        "text-file",
        "--owner",
        "example",
        "--repo",
        "example/project",
        "--file",
        str(board_file),
        "--issue",
        "41",
        "--format",
        "json",
    ]

    first = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert first.returncode == 0, first.stderr
    assert json.loads(first.stdout)["changed"] > 0
    saved = json.loads(board_file.read_text())
    item = saved["items"][0]
    assert item["number"] == 41
    assert item["status"] == "In progress"
    assert item["waits_for"] == [40]
    assert item["parent"] == "https://github.com/example/project/issues/39"
    assert item["pull_request"] == "https://github.com/example/project/pull/42"

    second = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert second.returncode == 0, second.stderr
    assert json.loads(second.stdout)["changed"] == 0
    assert json.loads(board_file.read_text()) == saved


@pytest.mark.parametrize("tool", [*TOOLS, "pebble"])
@pytest.mark.parametrize(
    ("label", "state", "expected_status"),
    [
        ("status:todo", "open", "To do"),
        ("status:in-progress", "open", "In progress"),
        ("status:in-review", "open", "In review"),
        ("status:blocked", "open", "Blocked"),
        ("status:done", "closed", "Done"),
    ],
)
def test_shared_status_and_relationship_contract(
    tmp_path: Path, tool: str, label: str, state: str, expected_status: str
) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": state,
        "labels": [{"name": label}],
        "parent": {"html_url": "https://github.com/example/project/issues/39"},
        "pull_request": {"html_url": "https://github.com/example/project/pull/42"},
    }
    blockers = [
        {
            "number": 40,
            "title": "Approve example design",
            "html_url": "https://github.com/example/project/issues/40",
        }
    ]
    fake_bin = _fake_gh(tmp_path, issue, blockers)
    board_file = tmp_path / "status.json"
    env = os.environ.copy()
    env["PATH"] = f"{fake_bin}{os.pathsep}{env['PATH']}"
    env["ISSUE_FILE"] = str(tmp_path / "issue.json")
    env["BLOCKERS_FILE"] = str(tmp_path / "blockers.json")
    env["PARENT_FILE"] = str(tmp_path / "parent.json")
    env["TIMELINE_FILE"] = str(tmp_path / "timeline.json")
    env["BOARD_STATE"] = str(tmp_path / "board.json")
    command = [
        sys.executable,
        str(SCRIPT),
        "sync",
        "--tool",
        tool,
        "--repo",
        "example/project",
        "--issue",
        "41",
        "--format",
        "json",
    ]
    if tool == "pebble":
        command[1] = str(install_pebble(tmp_path) / SCRIPT.name)
        repo = tmp_path / "input"
        repo.write_text(
            json.dumps(
                dict(
                    title=issue["title"],
                    url=issue["html_url"],
                    status=expected_status,
                    waits_for=[40],
                    parent="https://github.com/example/project/issues/39",
                    pull_request="https://github.com/example/project/pull/42",
                )
            )
        )
        command[command.index("example/project")] = str(repo)
        command.extend(["--source", tool, "--file", str(board_file)])
        saved_path = board_file
    elif tool in PROCESSES:
        saved_path = Path(env["BOARD_STATE"])
        command = confirmed(tmp_path, env, tool)
    elif tool == "github":
        command.extend(
            [
                "--owner",
                "example",
                "--project",
                "7",
                "--state-dir",
                str(tmp_path / "ownership"),
            ]
        )
        saved_path = Path(env["BOARD_STATE"])
    elif tool == "text-file":
        command.extend(["--file", str(board_file)])
        saved_path = board_file
    else:
        command = jira_command(tmp_path, env, tool)
        seed_relations(tmp_path)
        preview = subprocess.run(command, capture_output=True, text=True, env=env)
        assert preview.returncode == 0, preview.stderr
        saved_path = Path(env["BOARD_STATE"])
        assert not saved_path.exists()
        command.append("--apply")

    first = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert first.returncode == 0, first.stderr
    assert json.loads(first.stdout)["changed"] > 0
    saved = json.loads(saved_path.read_text())
    if tool in PROCESSES:
        board_item = observed(saved, PROCESSES[tool])
    elif tool in ("github", "text-file", "pebble"):
        board_item = saved["items"][0]
    else:
        board_item = jira_observation(
            saved["fields"],
            json.loads(env["JIRA_WORKFLOW"]),
            RELATIONS,
        )
    expected = {
        "number": 41,
        "title": issue["title"],
        "url": issue["html_url"],
        "status": expected_status,
        "waits_for": [40],
        "parent": "https://github.com/example/project/issues/39",
        "pull_request": "https://github.com/example/project/pull/42",
    }
    if tool in ("text-file", "pebble"):
        assert board_item == expected
    else:
        assert_card(board_item, expected)

    second = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert second.returncode == 0, second.stderr
    assert json.loads(second.stdout)["changed"] == 0
    assert json.loads(saved_path.read_text()) == saved
    if tool in ("standard", "custom"):
        verify = [*command[:2], "verify", expected_status, *command[2:]]
        env["JIRA_TEMPORARY_PROJECT"] = "example.atlassian.net/EX"
        checked = subprocess.run(verify, capture_output=True, text=True, env=env)
        assert checked.returncode == 0, checked.stderr


@pytest.mark.parametrize("tool", TOOLS)
@pytest.mark.parametrize("labels", [[], [{"name": "status:unrecognized"}]])
def test_unknown_status_fails_before_connecting_to_project(
    tmp_path: Path, tool: str, labels: list[dict[str, str]]
) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": labels,
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{fake_bin}{os.pathsep}{env['PATH']}",
            "ISSUE_FILE": str(tmp_path / "issue.json"),
            "BLOCKERS_FILE": str(tmp_path / "blockers.json"),
            "PARENT_FILE": str(tmp_path / "parent.json"),
            "TIMELINE_FILE": str(tmp_path / "timeline.json"),
            "BOARD_STATE": str(tmp_path / "board.json"),
        }
    )

    target = tmp_path / "status.json"
    command = [*_github_command(tmp_path), "--tool", tool, "--file", str(target)]
    if tool in PROCESSES:
        command = azure_command(tmp_path, env, PROCESSES[tool])
    elif tool not in ("github", "text-file"):
        command = jira_command(tmp_path, env, tool)
    result = subprocess.run(command, capture_output=True, text=True, env=env)
    assert result.returncode == 1
    assert "unknown status" in result.stderr
    assert not target.exists()
    assert not Path(env["BOARD_STATE"]).exists()


def test_issue_without_parent_remains_syncable(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    board_file = tmp_path / "status.json"
    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{fake_bin}{os.pathsep}{env['PATH']}",
            "ISSUE_FILE": str(tmp_path / "issue.json"),
            "BLOCKERS_FILE": str(tmp_path / "blockers.json"),
            "PARENT_FILE": str(tmp_path / "parent.json"),
            "TIMELINE_FILE": str(tmp_path / "timeline.json"),
            "BOARD_STATE": str(tmp_path / "board.json"),
        }
    )
    command = [
        sys.executable,
        str(SCRIPT),
        "sync",
        "--tool",
        "text-file",
        "--repo",
        "example/project",
        "--file",
        str(board_file),
        "--issue",
        "41",
        "--format",
        "json",
    ]

    result = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 0, result.stderr
    assert json.loads(board_file.read_text())["items"][0]["parent"] == ""


@pytest.mark.parametrize("tool", TOOLS)
@pytest.mark.parametrize(
    ("failure", "message"), [("GH_FAIL", "HTTP 403: Forbidden"), ("GH_SLOW", "timeout")]
)
def test_source_failure_before_connecting(
    tmp_path: Path, tool: str, failure: str, message: str
) -> None:
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, {}, []))
    env[failure] = "1"

    target = tmp_path / "status.json"
    command = [*_github_command(tmp_path), "--tool", tool, "--file", str(target)]
    if tool in PROCESSES:
        command = azure_command(tmp_path, env, PROCESSES[tool])
    elif tool not in ("github", "text-file"):
        command = jira_command(tmp_path, env, tool)
    if failure == "GH_SLOW":
        command.insert(1, CLOCK)
    result = subprocess.run(command, capture_output=True, text=True, env=env)

    assert result.returncode == 1
    assert message in result.stderr
    assert not target.exists()
    assert not Path(env["BOARD_STATE"]).exists()


@pytest.mark.parametrize("tool", TOOLS)
@pytest.mark.parametrize("approved", [False, True])
def test_private_repo_requires_explicit_approval(
    tmp_path: Path, approved: bool, tool: str
) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{fake_bin}{os.pathsep}{env['PATH']}",
            "ISSUE_FILE": str(tmp_path / "issue.json"),
            "BLOCKERS_FILE": str(tmp_path / "blockers.json"),
            "PARENT_FILE": str(tmp_path / "parent.json"),
            "TIMELINE_FILE": str(tmp_path / "timeline.json"),
            "BOARD_STATE": str(tmp_path / "board.json"),
            "REPO_PRIVATE": "1",
        }
    )
    command = _github_command(tmp_path)
    target_path = Path(env["BOARD_STATE"])
    if tool in PROCESSES:
        command = azure_command(tmp_path, env, PROCESSES[tool])
        if approved:
            command = confirmed(tmp_path, env, tool)
    elif tool == "text-file":
        command[command.index("--tool") + 1] = "text-file"
        target_path = tmp_path / "status.json"
        command.extend(["--file", str(target_path)])
    elif tool != "github":
        command = jira_command(tmp_path, env, tool)
        target_path = tmp_path / "ownership/jira-example.atlassian.net-EX.json"
    if approved:
        command.append("--allow-private-repo")

    result = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    if approved:
        assert result.returncode == 0, result.stderr
        assert target_path.exists()
    else:
        assert result.returncode == 1
        assert "explicit owner approval" in result.stderr
        assert not target_path.exists()


def test_issue_details_are_not_copied_to_project_fields(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
        "body": "Synthetic issue body.",
        "comments": [{"body": "Synthetic comment."}],
        "assignees": [{"login": "example-user"}],
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = _fake_environment(tmp_path, fake_bin)

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 0, result.stderr
    fields = json.loads(Path(env["BOARD_STATE"]).read_text())["items"][0]["fields"]
    allowed_fields = {
        "harness status",
        "waits for",
        "parent",
        "pull request",
        "harness managed",
    }
    assert set(fields) <= allowed_fields
    assert {"harness status", "harness managed"} <= set(fields)


def test_human_created_item_is_not_modified(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    human_item = {
        "id": "person-item",
        "url": issue["html_url"],
        "content": {"url": issue["html_url"], "title": issue["title"]},
        "fields": {"harness status": "Done", "personal note": "Keep unchanged."},
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = _fake_environment(tmp_path, fake_bin)
    Path(env["BOARD_STATE"]).write_text(
        json.dumps({"fields": [], "items": [human_item]})
    )

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 1
    saved = json.loads(Path(env["BOARD_STATE"]).read_text())
    assert saved["items"] == [human_item]


def test_incomplete_fields_prevent_setup(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, []))
    env["MISSING_FIELD"] = "1"
    result = subprocess.run(
        _github_command(tmp_path), capture_output=True, text=True, env=env
    )
    assert result.returncode == 1
    assert "Incomplete project fields" in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()


def test_human_created_field_is_not_adopted(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    human_field = {"id": "person-status", "name": "Harness status", "options": []}
    fields = [{"id": str(i), "name": f"Note {i}"} for i in range(100)]
    before = {"fields": [*fields, human_field], "items": []}
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = _fake_environment(tmp_path, fake_bin)
    Path(env["BOARD_STATE"]).write_text(json.dumps(before))

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 1
    assert "unowned project field" in result.stderr
    assert json.loads(Path(env["BOARD_STATE"]).read_text()) == before


def test_deleted_item_count_must_settle_before_recovery(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, []))
    command = _github_command(tmp_path)
    command.insert(1, CLOCK)
    env["STALE_COUNT"] = "10"
    result = subprocess.run(command, capture_output=True, text=True, env=env)
    assert "Incomplete project items" in result.stderr and result.returncode == 1
    state = Path(env["BOARD_STATE"])
    assert not json.loads(state.read_text())["items"]
    state.with_suffix(".stale").unlink()
    env["STALE_COUNT"] = "2"
    subprocess.run(command, check=True, capture_output=True, env=env)
    assert len(json.loads(state.read_text())["items"]) == 1


def test_removed_managed_item_is_restored_without_deleting_other_items(
    tmp_path: Path,
) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = _fake_environment(tmp_path, fake_bin)
    command = [*_github_command(tmp_path), "--format", "json"]
    first = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )
    assert first.returncode == 0, first.stderr
    state_path = Path(env["BOARD_STATE"])
    state = json.loads(state_path.read_text())
    other_item = {
        "id": "person-item",
        "url": "https://github.com/example/project/issues/99",
        "fields": {"personal note": "Keep unchanged."},
    }
    state["items"] = [other_item, *({"id": str(i)} for i in range(30))]
    state_path.write_text(json.dumps(state))

    repaired = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert repaired.returncode == 0, repaired.stderr
    assert json.loads(repaired.stdout)["changed"] > 0
    items = json.loads(state_path.read_text())["items"]
    assert other_item in items
    assert any(item.get("url") == issue["html_url"] for item in items)

    replacement = next(item for item in items if item.get("url") == issue["html_url"])
    repeat = subprocess.run(command, capture_output=True, text=True, env=env)
    assert json.loads(repeat.stdout)["changed"] == 0
    replacement["id"] = "human-copy"
    replacement["fields"]["harness status"] = "Blocked"
    before = json.loads(state_path.read_text())
    before["items"] = items
    state_path.write_text(json.dumps(before))
    refused = subprocess.run(command, capture_output=True, text=True, env=env)
    assert refused.returncode == 1
    assert json.loads(state_path.read_text()) == before


def test_later_pages_supply_open_blockers_and_latest_pr(tmp_path: Path) -> None:
    url = "https://github.com/example/project"
    issue = {
        "number": 41,
        "title": "Example",
        "state": "open",
        "html_url": f"{url}/issues/41",
        "labels": [{"name": "status:todo"}],
        "pull_request": {"html_url": f"{url}/pull/42"},
    }
    blockers: list[dict[str, object]] = [
        {
            "number": i,
            "html_url": f"{url}/issues/{i}",
            "state": "open" if i == 31 else "closed",
        }
        for i in range(1, 32)
    ]
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, blockers))
    path = Path(env["TIMELINE_FILE"])
    older = json.loads(path.read_text())[0]
    latest = json.loads(path.read_text())[0]
    latest["source"]["issue"]["pull_request"]["html_url"] = f"{url}/pull/43"
    path.write_text(json.dumps([older, *([{}] * 99), latest]))
    result = subprocess.run(
        [*_github_command(tmp_path), "--format", "json"],
        env=env,
        check=True,
        capture_output=True,
    )
    item = json.loads(result.stdout)["items"][0]
    assert item["waits_for"] == [31]
    assert item["pull_request"] == f"{url}/pull/43"


def test_sync_resumes_after_partial_writes(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Example",
        "state": "open",
        "html_url": "https://github.com/example/project/issues/41",
        "labels": [{"name": "status:todo"}],
    }
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, []))
    command = [*_github_command(tmp_path), "--format", "json"]
    for failure, count in [("Waits for", 0), ("edit", 1)]:
        failed = subprocess.run(
            command, env={**env, "FAIL_WRITE": failure}, capture_output=True
        )
        assert failed.returncode == 1
        state = json.loads(Path(env["BOARD_STATE"]).read_text())
        assert len(state["items"]) == count
        assert len(state["fields"]) == (5 if count else 1)
    for expected in (True, False):
        result = subprocess.run(command, env=env, capture_output=True, check=True)
        assert (json.loads(result.stdout)["changed"] > 0) is expected
