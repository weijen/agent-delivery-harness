"""Run the installed command with simulated Azure DevOps Services HTTP responses."""

import http.client
import io
import json
import os
import runpy
import sys
from pathlib import Path
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/azure_boards"
AGILE = ["New", "Active", "Resolved", "Active", "Closed"]
SCRUM = ["New", "Committed", "Committed", "Approved", "Done"]
KEYS = ["To do", "In progress", "In review", "Blocked", "Done"]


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
        "Task",
        "--state-dir",
        str(root / "local"),
    ]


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
        self.data = json.loads(body) if body else None

    def close(self) -> None:
        pass

    def getresponse(self) -> io.BytesIO:
        states = sorted(set(json.loads(os.environ["STATES"])))
        if self.path == "workitemtypes/Task/states":
            result = {"count": len(states), "value": [{"name": s} for s in states]}
        elif self.path == "wiql":
            result = {"workItems": []}
        else:
            raise AssertionError(self.path)
        return Response(json.dumps(result).encode())


if __name__ == "__main__":
    with patch.object(http.client, "HTTPSConnection", Service):
        runpy.run_path(str(SCRIPT), run_name="__main__")
