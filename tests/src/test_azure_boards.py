import json
import subprocess
from pathlib import Path

import pytest

from azure_fixture import AGILE, KEYS, PROCESSES, azure_command, confirmed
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


@pytest.mark.parametrize(
    ("private", "approved"), [(True, False), (True, True), (False, False)]
)
def test_external_pull_request_privacy(
    tmp_path: Path, private: bool, approved: bool
) -> None:
    _, env = setup_board(tmp_path)
    cmd = confirmed(tmp_path, env, "azure-agile")
    url = "https://github.com/example/other/pull/42"
    Path(env["TIMELINE_FILE"]).write_text(
        json.dumps(
            [
                {
                    "event": "cross-referenced",
                    "source": {"issue": {"pull_request": {"html_url": url}}},
                }
            ]
        )
    )
    gh = tmp_path / "bin/gh"
    gh.rename(tmp_path / "bin/source-gh")
    gh.write_text(f"""#!/bin/sh
if [ "$2" = repos/example/other ]; then
    echo '{json.dumps({"private": private})}'
else
    exec source-gh "$@"
fi
""")
    gh.chmod(0o755)
    if approved:
        cmd.append("--allow-private-repo")
    result = subprocess.run(cmd, env=env, capture_output=True, text=True)
    board = Path(env["BOARD_STATE"])
    if private and not approved:
        assert result.returncode == 1 and not board.exists()
    else:
        assert result.returncode == 0 and url in board.read_text()


def test_unmapped_template_state_stops_before_creation(tmp_path: Path) -> None:
    cmd, env = setup_board(tmp_path)
    mapping = dict(zip(KEYS, AGILE, strict=True))
    mapping["To do"] = "Active"
    preview = subprocess.run(
        cmd + ["--confirm-map", json.dumps(mapping)],
        env=env,
        capture_output=True,
        text=True,
    )
    apply = subprocess.run(cmd + ["--apply"], env=env, capture_output=True, text=True)
    assert not Path(env["BOARD_STATE"]).exists()
    assert preview.returncode == apply.returncode == 1
    assert "initial state" in preview.stderr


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


@pytest.mark.parametrize("tool", PROCESSES)
def test_reconcile_only_owned_items(tmp_path: Path, tool: str) -> None:
    _, env = setup_board(tmp_path)
    Path(env["TIMELINE_FILE"]).write_text(
        json.dumps(
            [
                {
                    "event": "cross-referenced",
                    "source": {
                        "issue": {
                            "pull_request": {
                                "html_url": "https://github.com/example/project/pull/42"
                            }
                        }
                    },
                }
            ]
        )
    )
    cmd = confirmed(tmp_path, env, tool)
    path = Path(env["BOARD_STATE"])
    subprocess.run(cmd, env=env, check=True)
    board = json.loads(path.read_text())
    item = board["items"][0]
    item["fields"]["System.State"] = "Unexpected"
    path.write_text(json.dumps(board))
    failed = subprocess.run(cmd, env=env, capture_output=True, text=True)
    assert failed.returncode == 1 and "unknown" in failed.stderr
    item["fields"]["System.State"] = PROCESSES[tool][-1]
    human = {"rel": "Hyperlink", "url": "https://example.org/notes"}
    Path(env["TIMELINE_FILE"]).write_text("[]")
    item["relations"].append(human)
    path.write_text(json.dumps(board))
    preview = subprocess.run(
        [a for a in cmd if a != "--apply"], env=env, capture_output=True, text=True
    )
    assert "System.State" in preview.stdout and json.loads(path.read_text()) == board
    subprocess.run(cmd, env=env, check=True)
    repaired = json.loads(path.read_text())["items"][0]
    assert len(repaired["relations"]) == 2
    assert (
        repaired["fields"]["System.State"] == "New" and human in repaired["relations"]
    )
    board["items"] = []
    path.write_text(json.dumps(board))
    subprocess.run(cmd, env=env, check=True)
    replacement = json.loads(path.read_text())
    assert replacement["items"][0]["id"] != item["id"]
    replacement["items"][0]["id"] = 999
    path.write_text(json.dumps(replacement))
    assert subprocess.run(cmd, env=env).returncode == 1
    assert json.loads(path.read_text()) == replacement


@pytest.mark.parametrize("tool", PROCESSES)
@pytest.mark.parametrize("failure", ["denied", "timeout", "lost"])
def test_failed_board_request(tmp_path: Path, tool: str, failure: str) -> None:
    _, env = setup_board(tmp_path)
    cmd = confirmed(tmp_path, env, tool)
    result = subprocess.run(
        cmd, env={**env, "ADO_FAILURE": failure}, capture_output=True, text=True
    )
    assert result.returncode == 1 and "fixture" not in result.stderr
    path = Path(env["BOARD_STATE"])
    if failure == "lost":
        before = path.read_text()
        assert subprocess.run(cmd, env=env).returncode == 1
        assert path.read_text() == before
    else:
        assert not path.exists()
