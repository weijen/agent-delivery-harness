"""Compare a provider observation with the shared status record."""

import json
import os
import sys
from pathlib import Path

SCRIPT = (
    Path(__file__).resolve().parents[2] / "scripts" / "lifecycle" / "project_status"
)


def assert_card(card: dict[str, object], expected: dict[str, object]) -> None:
    content = card["content"]
    assert isinstance(content, dict)
    fields = card.get("fields", card)
    assert isinstance(fields, dict)
    waits = fields.get("waits for", "")
    assert isinstance(waits, str)
    assert {
        "number": int(content["url"].split("/")[-1]),
        "title": content["title"],
        "url": content["url"],
        "status": fields["harness status"],
        "waits_for": [
            int(entry.split()[0][1:]) for entry in waits.split(", ") if entry
        ],
        "parent": fields.get("parent", ""),
        "pull_request": fields.get("pull request", ""),
    } == expected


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
    blockers_file.write_text(json.dumps([{"state": "open", **b} for b in blockers]))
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
        "if limit > 100: sys.exit('GraphQL: API rate limit exceeded for oversized fixture query')\n"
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
        "def pages(key, size):\n"
        "    rows = json.loads(Path(os.environ[key]).read_text())\n"
        "    values = [rows[i:i+size] for i in range(0,len(rows),size)] or [[]]\n"
        "    emit(values if '--paginate' in arguments and '--slurp' in arguments else values[0])\n"
        "if arguments[0] == 'api' and arguments[1].endswith('/blocked_by'):\n"
        "    pages('BLOCKERS_FILE',30)\n"
        "elif arguments[0] == 'api' and arguments[-1].startswith('repos/') and arguments[-1].count('/') == 2:\n"
        "    emit({'private': os.environ.get('REPO_PRIVATE') == '1'})\n"
        "elif arguments[0] == 'api' and arguments[-1].endswith('/parent'):\n"
        "    parent = Path(os.environ['PARENT_FILE']).read_text()\n"
        "    if parent == 'null':\n"
        "        print('gh: Not Found (HTTP 404)', file=sys.stderr)\n"
        "        raise SystemExit(1)\n"
        "    print(parent)\n"
        "elif arguments[0] == 'api' and '/timeline?' in arguments[1]:\n"
        "    pages('TIMELINE_FILE',100)\n"
        "elif arguments[:2] == ['api', 'graphql']:\n"
        "    assert 'id=project-id' in arguments\n"
        "    query = next(arg for arg in arguments if arg.startswith('query='))\n"
        "    assert 'fields(' in query and 'items(' not in query\n"
        "    rows = state['fields']\n"
        "    total = len(rows) + int(os.getenv('MISSING_FIELD', '0'))\n"
        "    result = [{'data': {'node': {'fields': {'nodes': rows[i:i+100], 'totalCount': total}}}} for i in range(0,max(1,len(rows)),100)]\n"
        "    emit(result if '--paginate' in arguments and '--slurp' in arguments else result[0])\n"
        "elif arguments[0] == 'api':\n"
        "    print(Path(os.environ['ISSUE_FILE']).read_text())\n"
        "elif arguments[:2] == ['project', 'view']:\n"
        "    emit({'id': 'project-id', 'items': {'totalCount': len(state['items'])}})\n"
        "elif arguments[:2] == ['project', 'field-list']:\n"
        "    sys.exit('field-list requests 100 nested items')\n"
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
        "    if os.getenv('STALE_COUNT') and not state['items']:\n"
        "        marker = state_path.with_suffix('.stale')\n"
        "        reads = int(marker.read_text()) if marker.exists() else 0\n"
        "        if reads < int(os.environ['STALE_COUNT']):\n"
        "            marker.write_text(str(reads+1))\n"
        "            emit({'items': [], 'totalCount': 1})\n"
        "            sys.exit(0)\n"
        "    if limit > 1 and len(state['items']) <= 1: sys.exit('oversized item read')\n"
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
