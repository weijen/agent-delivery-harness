"""Run the installed command with simulated Azure DevOps Services HTTP responses."""

import http.client
import io
import json
import os
import runpy
import subprocess
import sys
from pathlib import Path
from typing import Any
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/azure_boards"
AGILE = ["New", "Active", "Resolved", "Active", "Closed"]
SCRUM = ["New", "Committed", "Committed", "Approved", "Done"]
KEYS = ["To do", "In progress", "In review", "Blocked", "Done"]
PROCESSES = {"azure-agile": AGILE, "azure-scrum": SCRUM}


def azure_command(
    root: Path, env: dict[str, str], states: list[str] = AGILE
) -> list[str]:
    env.update(
        ADO_ORGANIZATION="https://dev.azure.com/example",
        ADO_TOKEN="fixture",
        STATES=json.dumps(states),
    )
    return [
        sys.executable,
        __file__,
        "sync",
        "--repo",
        "example/project",
        "--issue",
        "41",
        "--project",
        "Demo",
        "--type",
        "User Story" if states == AGILE else "Product Backlog Item",
        "--state-dir",
        str(root / "local"),
    ]


def confirmed(root: Path, env: dict[str, str], tool: str) -> list[str]:
    states = PROCESSES[tool]
    cmd = azure_command(root, env, states)
    if json.loads(Path(env["PARENT_FILE"]).read_text()):
        gh = root / "bin/gh"
        gh.rename(root / "bin/primary")
        gh.write_text("""#!/usr/bin/env python3
import json, runpy, sys
from pathlib import Path
path = sys.argv[2].split('/')
if len(path) > 4 and path[4] in ('39', '40'):
    n = int(path[4])
    if len(path) == 5:
        print(json.dumps(dict(number=n,title='Target',state='open',labels=[{'name':'status:todo'}],
                              html_url=f'https://github.com/example/project/issues/{n}')))
    elif path[-1] == 'parent':
        sys.exit('HTTP 404')
    else:
        print('[[]]')
else:
    runpy.run_path(str(Path(__file__).with_name('primary')), run_name='__main__')
""")
        gh.chmod(0o755)
        cmd.extend(["--issue", "39", "--issue", "40"])
    mapping = dict(zip(KEYS, states, strict=True))
    preview = subprocess.run(
        cmd
        + ["--confirm-map", json.dumps(mapping)]
        + (["--allow-private-repo"] if env.get("REPO_PRIVATE") == "1" else []),
        env=env,
        capture_output=True,
        text=True,
    )
    assert preview.returncode == 0, preview.stderr
    assert not Path(env["BOARD_STATE"]).exists()
    return cmd + ["--apply", "--format", "json"]


def observed(board: dict[str, Any], states: list[str]) -> dict[str, object]:
    item = board["items"][0]
    status, title = item["fields"]["System.Title"][1:].split("] ", 1)
    assert item["fields"]["System.State"] == states[KEYS.index(status)]
    links = {r["rel"]: r["url"] for r in item["relations"] if r["rel"] != "Hyperlink"}
    targets = {i["url"]: i["relations"][0]["url"] for i in board["items"][1:]}
    blocker = targets[links["System.LinkTypes.Dependency-Reverse"]]
    issue, pr = [r["url"] for r in item["relations"] if r["rel"] == "Hyperlink"]
    return {
        "content": {"title": title, "url": issue},
        "harness status": status,
        "waits for": "#" + blocker.split("/")[-1],
        "parent": targets[links["System.LinkTypes.Hierarchy-Reverse"]],
        "pull request": pr,
    }


class Response(io.BytesIO):
    status = 200


class Service:
    def __init__(self, host: str, timeout: int):
        assert host == "dev.azure.com" and timeout > 0

    def request(
        self, method: str, url: str, body: str, headers: dict[str, str]
    ) -> None:
        assert headers["Authorization"] == "Bearer fixture"
        assert url.startswith("/example/Demo/_apis/wit/")
        assert url.endswith("api-version=7.1")
        self.path = url.split("/wit/")[1].split("?")[0]
        self.method = method
        self.data = json.loads(body) if body else {}

    def close(self) -> None:
        pass

    def getresponse(self) -> io.BytesIO:
        if os.getenv("ADO_FAILURE") == "timeout":
            raise TimeoutError
        if os.getenv("ADO_FAILURE") == "denied":
            response = Response()
            response.status = 403
            return response
        states = sorted(set(json.loads(os.environ["STATES"])))
        file = Path(os.environ["BOARD_STATE"])
        board = json.loads(file.read_text()) if file.exists() else {"items": []}
        items = board["items"]
        kind = "User Story" if "Active" in states else "Product Backlog Item"
        result: dict[str, Any]
        if self.path.startswith("workitemtypes/") and self.path.endswith("/states"):
            result = {"count": len(states), "value": [{"name": s} for s in states]}
        elif self.path == "wiql":
            result = {"workItems": [{"id": i["id"]} for i in items]}
        elif self.path.startswith("recyclebin/"):
            result = {"id": self.path.split("/")[1]}
        elif self.path == "workitemsbatch":
            assert self.data["$expand"] == "Relations"
            found = [i for i in items if i["id"] in self.data["ids"]]
            result = {"count": len(found), "value": found}
        elif self.method == "GET" and self.path.startswith("workitems/$"):
            result = {
                "fields": {
                    "System.TeamProject": "Demo",
                    "System.WorkItemType": kind,
                    "System.State": "New",
                }
            }
        elif self.path.startswith("workitems/"):
            if self.method == "POST":
                assert self.path == "workitems/$" + kind.replace(" ", "%20")
                number = board.get("next", 101)
                board["next"] = number + 1
                result = {
                    "id": number,
                    "rev": 0,
                    "fields": {
                        "System.TeamProject": "Demo",
                        "System.State": "New",
                        "System.WorkItemType": kind,
                    },
                    "relations": [],
                    "url": f"https://dev.azure.com/example/_apis/wit/workItems/{number}",
                }
                items.append(result)
            else:
                assert self.method == "PATCH"
                result = next(
                    i for i in items if i["id"] == int(self.path.split("/")[1])
                )
                assert self.data.pop(0) == {
                    "op": "test",
                    "path": "/rev",
                    "value": result["rev"],
                }
            for change in self.data:
                _, area, name = change["path"].split("/")
                if area == "fields":
                    assert name in ("System.Title", "System.State")
                    result["fields"][name] = change["value"]
                elif change["op"] == "remove":
                    result["relations"].pop(int(name))
                else:
                    assert change["path"] == "/relations/-"
                    result["relations"].append(change["value"])
            result["rev"] += 1
            file.write_text(json.dumps(board))
            if os.getenv("ADO_FAILURE") == "lost":
                raise TimeoutError
        else:
            raise AssertionError(self.path)
        return Response(json.dumps(result).encode())


if __name__ == "__main__":
    with patch.object(http.client, "HTTPSConnection", Service):
        runpy.run_path(str(SCRIPT), run_name="__main__")
