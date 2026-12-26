"""Exercise both local report formats without a board or network."""

import json
import re
import runpy
import subprocess
import sys
import time
from pathlib import Path
from unittest.mock import patch
from xml.etree import ElementTree as ET

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/status_report"
STATES = ["In progress", "In review", "Blocked", "Done", "To do"]


def fixture(root: Path, size: int = 5) -> list[str]:
    config = {}
    for project in ("East", "West"):
        items = [
            dict(
                number=n,
                title=f"Task {n}",
                status=STATES[(n - 1) % 5],
                url=f"https://example.org/{project}/issues/{n}",
                parent="",
                pull_request="",
                waits_for=[1, 2] if n == 5 else [5] if n == 6 else [],
            )
            for n in range(1, size + 1)
        ]
        (root / project).write_text(
            json.dumps({"managed_by": "agent-delivery-harness", "items": items})
        )
        config[project] = {
            "file": project,
            "names": {"1": "Read maps", "2": "Review maps"},
            "actions": {"3": "Choose a scale"},
        }
    (root / "projects.json").write_text(json.dumps(config))
    return [sys.executable, str(SCRIPT), str(root / "projects.json")]


def generate(command: list[str], root: Path) -> tuple[str, str]:
    result = subprocess.run(command, capture_output=True, text=True, check=False)
    assert result.returncode == 0, result.stderr
    return (root / "status.html").read_text(), (root / "status.mmd").read_text()


def test_same_graph(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    page, graph = generate(command, tmp_path)
    assert generate(command, tmp_path) == (page, graph)
    for i, project in enumerate(("East", "West")):
        svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[i])
        assert project in "".join(svg.itertext())
        for n, status in enumerate([*STATES[:4], "Waiting"], 1):
            key = f"p{i}n{n}"
            node = svg.find(f".//g[@id='{key}']")
            assert node is not None
            line = next(line for line in graph.splitlines() if f'{key}["' in line)
            for label in (status, f"#{n}", "Read maps" if n == 1 else ""):
                assert label in line and label in "".join(node.itertext())
        edges = {f"p{i}n{n} --> p{i}n5" for n in (1, 2)}
        assert {e.attrib["aria-label"] for e in svg.findall(".//polyline")} == edges
        assert {
            line.strip() for line in graph.splitlines() if f" --> p{i}" in line
        } == edges


def test_loop_and_escaping(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    path = tmp_path / "East"
    data = json.loads(path.read_text())
    data["items"][0]["waits_for"] = [5]
    data["items"][3]["title"] = '"]\nclick x <script>'
    path.write_text(json.dumps(data))
    for output in generate(command, tmp_path):
        assert "Dependency loop" in output
        assert "click x <script>" not in output and "\nclick x" not in output


def test_layout(tmp_path: Path) -> None:
    command = fixture(tmp_path, 20)
    path = tmp_path / "West"
    data = json.loads(path.read_text())
    for item in data["items"]:
        item["status"] = "To do"
        item["waits_for"] = {3: [1], 4: [2], 5: [3]}.get(item["number"], [])
    path.write_text(json.dumps(data))
    page, _ = generate(command, tmp_path)
    charts = re.findall(r"<svg .*?</svg>", page, re.S)
    assert len(charts) == 2
    for markup in charts:
        svg = ET.fromstring(markup)
        boxes = svg.findall(".//rect")
        assert len(boxes) == 20
        bottom = right = 0
        for box in boxes:
            assert int(box.attrib["y"]) > bottom
            bottom = int(box.attrib["y"]) + int(box.attrib["height"])
            right = max(right, int(box.attrib["x"]) + int(box.attrib["width"]))
        lanes: dict[int, range] = {}
        ports: set[int] = set()
        for edge in svg.findall(".//polyline"):
            points = [
                tuple(map(int, p.split(","))) for p in edge.attrib["points"].split()
            ]
            (x, a), (lane, b), (other, c), (end, d) = points
            assert x == end == right < lane == other and a == b and c == d
            assert lane not in lanes and not ports.intersection((a, d))
            assert all(a not in span and d not in span for span in lanes.values())
            lanes[lane] = range(min(a, d), max(a, d) + 1)
            ports.update((a, d))
        assert len(lanes) == 3


def test_preserve_other_files(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    existing = tmp_path / "status.html"
    existing.write_text("Other report")
    assert subprocess.run(command, check=False).returncode != 0
    assert existing.read_text() == "Other report"


def test_owner_groups(tmp_path: Path) -> None:
    page, graph = generate(fixture(tmp_path), tmp_path)
    chart, owner, active, waiting, done = re.split(
        r"<h2>(?:Needs the owner|Being built|Waiting, and for what|Done)</h2>", page
    )
    assert "<svg " in chart and "Choose a scale" in owner and "Choose a scale" in graph
    assert "Task 3 (outcome name missing)" in owner and "Review maps" in active
    assert "Task 5" in waiting and "Read maps" in waiting and "Review maps" in waiting
    assert "Task 4" in done and "Task 5" not in owner
    assert "prefers-color-scheme: dark" in page and 'html[data-theme="dark"]' in page


def test_watch(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    snapshot = tmp_path / "East"
    calls: list[int] = []

    def tick(seconds: int) -> None:
        page = (tmp_path / "status.html").read_text()
        graph = (tmp_path / "status.mmd").read_text()
        refresh = re.search(r'http-equiv="refresh" content="(\d+)"', page)
        assert refresh and 0 < seconds <= 120 - int(refresh[1])
        if calls:
            assert "p0n1 --> p0n5" in graph and "p0n1 --&gt; p0n5" in page
            assert "Waits for #35;1" not in graph.split("subgraph p1")[0]
            assert "Waits for #35;2" in graph
            svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[0])
            assert {e.get("class") for e in svg.findall("polyline")} == {"done", "open"}
            assert "Read maps<br/>Done" in graph
            raise StopIteration
        calls.append(seconds)
        data = json.loads(snapshot.read_text())
        data["items"][0]["status"] = "Done"
        snapshot.write_text(json.dumps(data))

    with (
        patch.object(sys, "argv", [*command[1:], "--watch"]),
        patch.object(time, "sleep", tick),
    ):
        try:
            runpy.run_path(str(SCRIPT), run_name="__main__")
        except StopIteration:
            return
    raise AssertionError("watch stopped before the next snapshot")
