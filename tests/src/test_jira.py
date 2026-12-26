import json
import subprocess
from pathlib import Path

import pytest
from jira_fixture import jira_command, seed_relations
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


def test_temporary_contract_requires_exact_target(
    jira: tuple[list[str], dict[str, str]],
) -> None:
    command, env = jira
    env["JIRA_TEMPORARY_PROJECT"] = "example.atlassian.net/OTHER"
    result = run([*command[:2], "verify", "In review", *command[2:], "--apply"], env)
    assert result.returncode != 0 and "JIRA_TEMPORARY_PROJECT" in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()


@pytest.mark.parametrize("private", [True, False])
def test_cross_repository_pr_consent(
    tmp_path: Path, jira: tuple[list[str], dict[str, str]], private: bool
) -> None:
    command, env = jira
    url = "https://github.com/example/other/pull/12"
    source = {"issue": {"pull_request": {"html_url": url}}}
    Path(env["TIMELINE_FILE"]).write_text(
        json.dumps([{"event": "cross-referenced", "source": source}])
    )
    gh = tmp_path / "bin/gh"
    gh.rename(gh.with_name("source-gh"))
    gh.write_text(
        "#!/bin/sh\n"
        'if [ "$2" = repos/example/other ]; then\n'
        f"  echo '{json.dumps({'private': private})}'\n"
        'else exec source-gh "$@"; fi\n'
    )
    gh.chmod(0o755)
    if private:
        denied = run([*command, "--allow-private-repo"], env)
        assert denied.returncode == 1 and "approval" in denied.stderr
        assert url not in denied.stderr + denied.stdout
        command.extend(["--allow-private-pr-repo", "example/other"])
    assert run(command, env).returncode == 0
    assert run([*command, "--apply"], env).returncode == 0
    assert url in Path(env["BOARD_STATE"]).read_text()


def test_closed_blocker_removes_only_owned_link(
    tmp_path: Path, jira: tuple[list[str], dict[str, str]]
) -> None:
    command, env = jira
    seed_relations(tmp_path)
    blockers = Path(env["BLOCKERS_FILE"])
    blockers.write_text(
        json.dumps(
            [
                {
                    "number": 40,
                    "html_url": "https://github.com/example/project/issues/40",
                    "state": "open",
                }
            ]
        )
    )
    assert run(command, env).returncode == 0
    command.append("--apply")
    interrupted = run(command, dict(env, SIM_FAIL="readback"))
    assert interrupted.returncode == 1 and "timeout" in interrupted.stderr
    assert run(command, env).returncode == 0
    path = Path(env["BOARD_STATE"])
    card = json.loads(path.read_text())
    links = card["fields"]["issuelinks"]
    assert len(links) == 1
    human = dict(links[0], id="74", inwardIssue={"id": "50"})
    links.append(human)
    path.write_text(json.dumps(card))
    blockers.write_text("[]")
    assert run(command, env).returncode == 0
    assert json.loads(path.read_text())["fields"]["issuelinks"] == [human]


def test_preview_then_apply_and_repair(jira: tuple[list[str], dict[str, str]]) -> None:
    command, env = jira
    board = Path(env["BOARD_STATE"])
    first = run([*command, "--apply"], env)
    assert first.returncode == 0, first.stderr
    assert "not verified with a real Jira project" in first.stderr.splitlines()[0]
    assert "Checking" in first.stderr and "Migration" in first.stderr
    assert not board.exists() and json.loads(first.stdout)["changed"] == 0
    assert run(command, env).returncode == 0 and not board.exists()
    command.append("--apply")
    for _ in range(2):
        result = run(command, env)
        assert result.returncode == 0, result.stderr
        assert "not for export" not in board.read_text()
        card = json.loads(board.read_text())
        assert card["fields"]["status"]["name"] == "Checking"
        card["fields"]["status"]["name"] = "Waiting"
        board.write_text(json.dumps(card))
    card["fields"]["status"]["name"] = "Unmapped"
    board.write_text(json.dumps(card))
    result = run(command, env)
    assert result.returncode == 1 and "Unmapped" in result.stderr
    assert json.loads(board.read_text()) == card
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
    if failure == "mapping":
        assert "Checking" in result.stderr and "Released" in result.stderr
    assert not Path(env["BOARD_STATE"]).exists()
