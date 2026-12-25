"""Shared translator contract tests using a simulated GitHub API."""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "lifecycle" / "project_status"


def _fake_gh(
    tmp_path: Path, issue: dict[str, object], blockers: list[dict[str, object]]
) -> Path:
    fake_bin = tmp_path / "bin"
    fake_bin.mkdir()
    issue_file = tmp_path / "issue.json"
    issue_data = dict(issue)
    parent = issue_data.pop("parent", None)
    pull_request = issue_data.pop("pull_request", None)
    issue_file.write_text(json.dumps(issue_data))
    blockers_file = tmp_path / "blockers.json"
    blockers_file.write_text(json.dumps(blockers))
    (tmp_path / "parent.json").write_text(json.dumps(parent))
    timeline = (
        []
        if pull_request is None
        else [
            {
                "event": "cross-referenced",
                "source": {"issue": {"pull_request": pull_request}},
            }
        ]
    )
    (tmp_path / "timeline.json").write_text(json.dumps(timeline))
    executable = fake_bin / "gh"
    executable.write_text(
        "#!/usr/bin/env python3\n"
        "import json\n"
        "import os\n"
        "import sys\n"
        "import time\n"
        "from pathlib import Path\n"
        "arguments = sys.argv[1:]\n"
        "limit = int(arguments[arguments.index('--limit') + 1]) if '--limit' in arguments else 30\n"
        "state_path = Path(os.environ['BOARD_STATE'])\n"
        "state = json.loads(state_path.read_text()) if state_path.exists() else {'fields': [], 'items': []}\n"
        "def save():\n"
        "    state_path.write_text(json.dumps(state, sort_keys=True))\n"
        "def emit(value):\n"
        "    print(json.dumps(value))\n"
        "if os.environ.get('GH_FAIL') == '1':\n"
        "    print('HTTP 403: Forbidden', file=sys.stderr)\n"
        "    raise SystemExit(1)\n"
        "if os.environ.get('GH_SLOW') == '1':\n"
        "    time.sleep(40)\n"
        "if arguments[0] == 'api' and arguments[-1].endswith('/blocked_by'):\n"
        "    print(Path(os.environ['BLOCKERS_FILE']).read_text())\n"
        "elif arguments[0] == 'api' and arguments[-1].startswith('repos/') and arguments[-1].count('/') == 2:\n"
        "    emit({'private': os.environ.get('REPO_PRIVATE') == '1'})\n"
        "elif arguments[0] == 'api' and arguments[-1].endswith('/parent'):\n"
        "    parent = Path(os.environ['PARENT_FILE']).read_text()\n"
        "    if parent == 'null':\n"
        "        print('gh: Not Found (HTTP 404)', file=sys.stderr)\n"
        "        raise SystemExit(1)\n"
        "    print(parent)\n"
        "elif arguments[0] == 'api' and '/timeline?' in arguments[-1]:\n"
        "    print(Path(os.environ['TIMELINE_FILE']).read_text())\n"
        "elif arguments[0] == 'api':\n"
        "    print(Path(os.environ['ISSUE_FILE']).read_text())\n"
        "elif arguments[:2] == ['project', 'view']:\n"
        "    emit({'id': 'project-id'})\n"
        "elif arguments[:2] == ['project', 'field-list']:\n"
        "    emit({'fields': state['fields'][:limit], 'totalCount': len(state['fields'])})\n"
        "elif arguments[:2] == ['project', 'field-create']:\n"
        "    name = arguments[arguments.index('--name') + 1]\n"
        "    if os.getenv('FAIL_WRITE') == name: sys.exit(1)\n"
        "    field = {'id': name.casefold().replace(' ', '-'), 'name': name}\n"
        "    if name == 'Harness status':\n"
        "        field['options'] = [{'name': option, 'id': option.casefold().replace(' ', '-')} for option in ['To do', 'In progress', 'In review', 'Blocked', 'Done']]\n"
        "    state['fields'].append(field)\n"
        "    save()\n"
        "    emit(field)\n"
        "elif arguments[:2] == ['project', 'item-list']:\n"
        "    emit({'items': state['items'][:limit], 'totalCount': len(state['items'])})\n"
        "elif arguments[:2] == ['project', 'item-add']:\n"
        "    url = arguments[arguments.index('--url') + 1]\n"
        "    issue = json.loads(Path(os.environ['ISSUE_FILE']).read_text())\n"
        "    item = {'id': f'item-{len(state[\"items\"]) + 1}', 'url': url, 'content': {'url': url, 'title': issue['title']}, 'fields': {}}\n"
        "    state['items'].append(item)\n"
        "    save()\n"
        "    emit({'id': item['id']})\n"
        "elif arguments[:2] == ['project', 'item-edit']:\n"
        "    if os.getenv('FAIL_WRITE') == 'edit': sys.exit(1)\n"
        "    item = next(item for item in state['items'] if item['id'] == arguments[arguments.index('--id') + 1])\n"
        "    field_id = arguments[arguments.index('--field-id') + 1]\n"
        "    field = next(field for field in state['fields'] if field['id'] == field_id)\n"
        "    if '--single-select-option-id' in arguments:\n"
        "        option_id = arguments[arguments.index('--single-select-option-id') + 1]\n"
        "        value = next(option['name'] for option in field['options'] if option['id'] == option_id)\n"
        "    else:\n"
        "        value = arguments[arguments.index('--text') + 1]\n"
        "    item['fields'][field['name'].casefold()] = value\n"
        "    save()\n"
        "else:\n"
        "    raise SystemExit(f'unexpected fake gh command: {arguments!r}')\n"
    )
    executable.chmod(0o755)
    return fake_bin


def _github_command(tmp_path: Path) -> list[str]:
    return [
        sys.executable,
        str(SCRIPT),
        "sync",
        "--tool",
        "github",
        "--owner",
        "example",
        "--repo",
        "example/project",
        "--project",
        "7",
        "--state-dir",
        str(tmp_path / "ownership"),
        "--issue",
        "41",
    ]


def _fake_environment(tmp_path: Path, fake_bin: Path) -> dict[str, str]:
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
    return env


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


@pytest.mark.parametrize("tool", ["github", "text-file"])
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
    if tool == "github":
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
    else:
        command.extend(["--file", str(board_file)])
        saved_path = board_file

    first = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert first.returncode == 0, first.stderr
    assert json.loads(first.stdout)["changed"] > 0
    saved = json.loads(saved_path.read_text())
    board_item = saved["items"][0]
    if tool == "text-file":
        normalized = board_item
    else:
        fields = board_item["fields"]
        normalized = {
            "number": 41,
            "title": board_item["content"]["title"],
            "url": board_item["url"],
            "status": fields["harness status"],
            "waits_for": [40] if "#40" in fields["waits for"] else [],
            "parent": fields["parent"],
            "pull_request": fields["pull request"],
        }
    assert normalized["number"] == 41
    assert normalized["title"] == issue["title"]
    assert normalized["url"] == issue["html_url"]
    assert normalized["status"] == expected_status
    assert normalized["waits_for"] == [40]
    assert normalized["parent"] == "https://github.com/example/project/issues/39"
    assert normalized["pull_request"] == "https://github.com/example/project/pull/42"

    second = subprocess.run(
        command, check=False, capture_output=True, text=True, env=env
    )

    assert second.returncode == 0, second.stderr
    assert json.loads(second.stdout)["changed"] == 0
    assert json.loads(saved_path.read_text()) == saved


@pytest.mark.parametrize("tool", ["github", "text-file"])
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


def test_access_failure_is_reported_without_connecting(tmp_path: Path) -> None:
    fake_bin = _fake_gh(tmp_path, {}, [])
    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{fake_bin}{os.pathsep}{env['PATH']}",
            "ISSUE_FILE": str(tmp_path / "issue.json"),
            "BLOCKERS_FILE": str(tmp_path / "blockers.json"),
            "PARENT_FILE": str(tmp_path / "parent.json"),
            "TIMELINE_FILE": str(tmp_path / "timeline.json"),
            "BOARD_STATE": str(tmp_path / "board.json"),
            "GH_FAIL": "1",
        }
    )

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 1
    assert "HTTP 403: Forbidden" in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()


@pytest.mark.parametrize("tool", ["github", "text-file"])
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
    if tool == "text-file":
        command[command.index("--tool") + 1] = "text-file"
        target_path = tmp_path / "status.json"
        command.extend(["--file", str(target_path)])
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


def test_human_created_field_is_not_adopted(tmp_path: Path) -> None:
    issue = {
        "number": 41,
        "title": "Prepare example migration",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    human_field = {"id": "person-status", "name": "Harness status", "options": []}
    fields = [{"id": str(i), "name": f"Note {i}"} for i in range(30)]
    before = {"fields": [*fields, human_field], "items": []}
    fake_bin = _fake_gh(tmp_path, issue, [])
    env = _fake_environment(tmp_path, fake_bin)
    Path(env["BOARD_STATE"]).write_text(json.dumps(before))

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 1
    assert json.loads(Path(env["BOARD_STATE"]).read_text()) == before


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


def test_timeout_is_reported_without_connecting(tmp_path: Path) -> None:
    fake_bin = _fake_gh(tmp_path, {}, [])
    env = os.environ.copy()
    env.update(
        {
            "PATH": f"{fake_bin}{os.pathsep}{env['PATH']}",
            "ISSUE_FILE": str(tmp_path / "issue.json"),
            "BLOCKERS_FILE": str(tmp_path / "blockers.json"),
            "PARENT_FILE": str(tmp_path / "parent.json"),
            "TIMELINE_FILE": str(tmp_path / "timeline.json"),
            "BOARD_STATE": str(tmp_path / "board.json"),
            "GH_SLOW": "1",
        }
    )

    result = subprocess.run(
        _github_command(tmp_path), check=False, capture_output=True, text=True, env=env
    )

    assert result.returncode == 1
    assert "timeout" in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()
