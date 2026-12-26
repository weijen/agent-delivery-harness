"""Run the Jira CLI with an in-process Jira Cloud REST simulation."""

import http.client
import json
import os
import runpy
import sys
from pathlib import Path
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/project_status_jira"
STATES = ["To do", "In progress", "In review", "Blocked", "Done"]
WORKFLOWS = {
    "standard": STATES,
    "custom": ["Queue", "Active", "Checking", "Waiting", "Released"],
}


def jira_command(tmp: Path, env: dict[str, str], workflow: str = "custom") -> list[str]:
    env.update(
        JIRA_HOST="example.atlassian.net",
        JIRA_EMAIL="test@example.invalid",
        JIRA_API_TOKEN="synthetic",
        JIRA_WORKFLOW=json.dumps(dict(zip(STATES, WORKFLOWS[workflow], strict=True))),
        SIM_WORKFLOW=workflow,
    )
    return [
        sys.executable,
        __file__,
        "sync",
        "--repo",
        "example/project",
        "--project",
        "EX",
        "--sample",
        "EX-1",
        "--issue",
        "41",
        "--state-dir",
        str(tmp / "ownership"),
        "--format",
        "json",
    ]


def simulate() -> None:
    path = Path(os.environ["BOARD_STATE"])
    names = WORKFLOWS[os.environ["SIM_WORKFLOW"]]
    board = json.loads(path.read_text()) if path.exists() else {}
    failure = os.environ.get("SIM_FAIL")
    with patch.object(http.client, "HTTPSConnection") as connection:
        client = connection.return_value

        def request(method: str, url: str, body: bytes | None, headers: dict[str, str]) -> None:
            assert headers["Authorization"].startswith("Basic ")
            assert url.startswith("/rest/api/3/")
            endpoint = url.removeprefix("/rest/api/3/").split("?")[0]
            payload = json.loads(body) if body else {}
            response = client.getresponse.return_value
            response.status = 200
            data = {}
            if failure == "timeout":
                raise TimeoutError
            if failure == "denied":
                response.status = 403
            elif endpoint.endswith("/transitions"):
                if method == "GET":
                    data = {
                        "transitions": [
                            {"id": str(i), "to": {"name": name}}
                            for i, name in enumerate(names, 10)
                            if name != failure
                        ]
                    }
                else:
                    assert method == "POST"
                    board["fields"]["status"]["name"] = names[int(payload["transition"]["id"]) - 10]
                    response.status = 204
            elif endpoint == "issue/EX-1":
                data = {
                    "fields": {
                        "status": {"name": names[0]},
                        "issuetype": {"id": "5"},
                        "project": {"key": "EX"},
                    }
                }
            elif endpoint == "issue":
                assert method == "POST" and not board
                board.update(id="101", key="EX-2", fields=payload["fields"])
                board["fields"].update(status={"name": names[0]}, issuelinks=[])
                data = {"id": "101", "key": "EX-2"}
                response.status = 201
            elif endpoint == "issue/101" and method == "GET":
                if not board:
                    response.status = 404
                data = board
            else:
                raise AssertionError((method, endpoint))
            if method != "GET":
                board["writes"] = board.get("writes", 0) + 1
                path.write_text(json.dumps(board))
            response.read.return_value = (
                json.dumps(data).encode() if response.status != 204 else b""
            )

        client.request.side_effect = request
        runpy.run_path(str(SCRIPT), run_name="__main__")


if __name__ == "__main__":
    simulate()
