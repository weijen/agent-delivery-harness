"""Run the Jira CLI with an in-process Jira Cloud REST simulation."""

import http.client
import json
import os
import runpy
import sys
from pathlib import Path
from typing import TypedDict
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/project_status_jira"
STATES = ["To do", "In progress", "In review", "Blocked", "Done"]
RELATIONS = {str(n): f"https://github.com/example/project/issues/{n}" for n in (39, 40)}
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


def seed_relations(tmp: Path) -> None:
    state = tmp / "ownership/jira-example.atlassian.net-EX.json"
    state.parent.mkdir()
    items = {url: key for key, url in RELATIONS.items()}
    state.write_text(json.dumps({"items": items}))


class DocumentNode(TypedDict, total=False):
    content: list["DocumentNode"]
    marks: list[dict[str, dict[str, str]]]


class JiraFields(TypedDict):
    summary: str
    status: dict[str, str]
    parent: dict[str, str]
    issuelinks: list[dict[str, dict[str, str]]]
    description: DocumentNode


def jira_observation(
    fields: JiraFields, mapping: dict[str, str], urls: dict[str, str]
) -> dict[str, object]:
    source, pr = [
        p["content"][0]["marks"][0]["attrs"]["href"]
        for p in fields["description"]["content"]
    ]
    return {
        "content": {"title": fields["summary"], "url": source},
        "harness status": {v: k for k, v in mapping.items()}[fields["status"]["name"]],
        "waits for": ", ".join(
            "#" + urls[link["inwardIssue"]["id"]].rsplit("/", 1)[1]
            for link in fields["issuelinks"]
            if link["type"]["name"] == "Blocks" and "inwardIssue" in link
        ),
        "parent": urls[fields["parent"]["id"]],
        "pull request": pr,
    }


def simulate() -> None:
    path = Path(os.environ["BOARD_STATE"])
    names = WORKFLOWS[os.environ["SIM_WORKFLOW"]]
    board = json.loads(path.read_text()) if path.exists() else {}
    failure = os.environ.get("SIM_FAIL")
    with patch.object(http.client, "HTTPSConnection") as connection:
        client = connection.return_value

        def request(
            method: str, url: str, body: bytes | None, headers: dict[str, str]
        ) -> None:
            assert headers["Authorization"].startswith("Basic ")
            assert url.startswith("/rest/api/3/")
            endpoint = url.removeprefix("/rest/api/3/").split("?")[0]
            payload = json.loads(body) if body else {}
            response = client.getresponse.return_value
            response.status = 200
            data: dict[str, object] = {}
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
                    board["fields"]["status"]["name"] = names[
                        int(payload["transition"]["id"]) - 10
                    ]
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
            elif endpoint in ("issue/39", "issue/40") and method == "GET":
                data = {
                    "id": endpoint.split("/")[1],
                    "fields": {"project": {"key": "EX"}},
                }
            elif endpoint == "issueLink" and method == "POST":
                assert payload == {
                    "type": {"name": "Blocks"},
                    "inwardIssue": {"id": "40"},
                    "outwardIssue": {"id": "101"},
                }
                board["fields"]["issuelinks"].append(
                    {
                        "id": "73",
                        "type": {"name": "Blocks", "inward": "is blocked by"},
                        "inwardIssue": {"id": "40"},
                    }
                )
                response.status = 201
            elif endpoint == "issueLink/73" and method == "DELETE":
                board["fields"]["issuelinks"] = [
                    link for link in board["fields"]["issuelinks"] if link["id"] != "73"
                ]
                response.status = 204
            elif endpoint == "issue/101" and method == "GET":
                if failure == "readback" and board["fields"]["issuelinks"]:
                    raise TimeoutError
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
        if sys.argv[1] == "verify":
            sys.argv.pop(1)
            runpy.run_path(
                str(Path(__file__).with_name("verify_jira.py")), run_name="__main__"
            )
        else:
            runpy.run_path(str(SCRIPT), run_name="__main__")


if __name__ == "__main__":
    simulate()
