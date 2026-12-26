"""Exercise both local report formats without a board or network."""

import json
import re
import subprocess
import sys
from pathlib import Path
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
    page, _ = generate(fixture(tmp_path, 20), tmp_path)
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
