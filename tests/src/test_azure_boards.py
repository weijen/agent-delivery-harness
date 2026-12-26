import json
import subprocess
from pathlib import Path

from azure_fixture import AGILE, KEYS, azure_command
from project_status_fixture import _fake_environment, _fake_gh


def setup_board(root: Path) -> tuple[list[str], dict[str, str]]:
    issue = {
        "number": 41,
        "html_url": "https://github.com/example/project/issues/41",
        "title": "Example",
        "state": "open",
        "labels": [{"name": "status:todo"}],
    }
    env = _fake_environment(root, _fake_gh(root, issue, []))
    return azure_command(root, env), env


def test_preview_requires_confirmation_and_rechecks_states(tmp_path: Path) -> None:
    cmd, env = setup_board(tmp_path)
    first = subprocess.run(cmd, env=env, capture_output=True, text=True)
    assert (
        first.returncode == 1
        and "not verified with a real Azure DevOps project" in first.stderr
    )
    assert all(name in first.stderr for name in KEYS + AGILE)
    confirm = ["--confirm-map", json.dumps(dict(zip(KEYS, AGILE, strict=True)))]
    for extra in (confirm, []):
        preview = subprocess.run(cmd + extra, env=env, capture_output=True, text=True)
        assert preview.returncode == 0, preview.stderr
        assert "create #41" in preview.stdout and "New" in preview.stdout
    env["STATES"] = '["New"]'
    stale = subprocess.run(cmd, env=env, capture_output=True, text=True)
    assert stale.returncode == 1 and "unknown" in stale.stderr
