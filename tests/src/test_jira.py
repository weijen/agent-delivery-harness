import json
import subprocess
from pathlib import Path

import pytest
from jira_fixture import jira_command
from project_status_fixture import _fake_environment, _fake_gh


@pytest.fixture
def jira(tmp_path: Path) -> tuple[list[str], dict[str, str]]:
    issue = {
        "number": 41,
        "title": "Migration",
        "body": "not for export",
        "html_url": "https://github.com/example/project/issues/41",
        "state": "open",
        "labels": [{"name": "status:in-review"}],
    }
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, []))
    return jira_command(tmp_path, env), env


def run(command: list[str], env: dict[str, str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(command, env=env, text=True, capture_output=True)


def test_preview_then_apply_and_repair(jira: tuple[list[str], dict[str, str]]) -> None:
    command, env = jira
    board = Path(env["BOARD_STATE"])
    first = run([*command, "--apply"], env)
    assert first.returncode == 0, first.stderr
    assert "not verified with a real Jira project" in first.stderr.splitlines()[0]
    assert "Checking" in first.stderr and "Migration" in first.stderr
    assert not board.exists() and json.loads(first.stdout)["changed"] == 0
    command.append("--apply")
    for _ in range(2):
        result = run(command, env)
        assert result.returncode == 0, result.stderr
        assert "not for export" not in board.read_text()
        card = json.loads(board.read_text())
        assert card["fields"]["status"]["name"] == "Checking"
        card["fields"]["status"]["name"] = "Waiting"
        board.write_text(json.dumps(card))
    board.unlink()
    assert run(command, env).returncode == 0 and board.exists()


@pytest.mark.parametrize(
    ("failure", "message"),
    [
        ("denied", "403"),
        ("timeout", "timeout"),
        ("Checking", "unreachable"),
        ("mapping", "mapping"),
    ],
)
def test_refuses_unsafe_sync(
    jira: tuple[list[str], dict[str, str]], failure: str, message: str
) -> None:
    command, env = jira
    if failure == "mapping":
        env["JIRA_WORKFLOW"] = "{}"
    result = run(command, dict(env, SIM_FAIL=failure))
    assert result.returncode == 1 and message in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()
