"""Exercise both local report formats without a board or network."""

import fcntl
import json
import os
import re
import runpy
import shutil
import subprocess
import sys
import time
import uuid
from collections.abc import Callable
from itertools import combinations
from pathlib import Path
from unittest.mock import patch
from xml.etree import ElementTree as ET

import pytest

SCRIPT = Path(__file__).resolve().parents[2] / "scripts/lifecycle/status_report"
STATES = ["In progress", "In review", "Blocked", "Done", "To do"]


@pytest.mark.parametrize("multiple", [False, True])
def test_status_command(tmp_path: Path, multiple: bool) -> None:
    repo = tmp_path / "maps project"
    subprocess.run(["git", "init", "-q", repo], check=True)
    subprocess.run(
        [SCRIPT.parents[1] / "install-harness.sh", repo, "--write"],
        check=True,
        stdout=subprocess.DEVNULL,
    )
    (repo / ".github/harness-identity.env").write_text(
        "HARNESS_GH_ACCOUNT=east\nHARNESS_GIT_EMAIL=test@example.invalid\n"
    )
    command = repo / "scripts/status.sh"
    parent = dict(issue("east"), labels=[{"name": "batch"}])
    archived = dict(
        issue("east", 3),
        state="closed",
        sub_issues_summary={"total": 1},
        labels=[{"name": "status:done"}, {"name": "status:todo"}],
    )
    part = dict(issue("east", 4), state="closed")
    gh = tmp_path / "gh"
    gh.write_text(f"""#!/bin/sh
case "$*" in
  "auth token"*) echo synthetic-login; exit;;
  "api user --jq .login") echo east; exit;;
  "repo view"*) echo "east/$(cat project)"; exit;;
esac
test "$GH_TOKEN" = synthetic-login || exit 2
printf 'HTTP/2 200 OK\\r\\n\\r\\n'
case "$4" in
  /user) echo '{{"login":"east"}}';;
  /repos/east/maps/issues\\?*state=all*) echo '{json.dumps([issue("east", 2), parent, archived])}';;
  /repos/east/maps/issues\\?*) echo '{json.dumps([issue("east", 2), parent])}';;
  /repos/east/maps/issues/3/sub_issues\\?*) echo '{json.dumps([part])}';;
  /repos/east/routes/issues\\?*) echo '[]';;
  *) exit 3;;
esac
""")
    gh.chmod(0o755)
    browser = tmp_path / "browser"
    browser.write_text('#!/bin/sh\necho "$1" >> "$OPENED"\n')
    browser.chmod(0o755)
    opened = tmp_path / "opened"
    env = dict(
        os.environ,
        PATH=f"{tmp_path}:{os.environ['PATH']}",
        BROWSER=str(browser),
        OPENED=str(opened),
    )

    def run(*args: str) -> str:
        return subprocess.check_output(
            [command, *args], env=env, text=True, timeout=15
        ).strip()

    state = repo / ".copilot-tracking/status"
    page = state / "status.html"
    (repo / "project").write_text("maps")
    if multiple:
        other = tmp_path / "routes"
        subprocess.run(["git", "init", "-q", other], check=True)
        (other / ".github").mkdir()
        shutil.copy(repo / ".github/harness-identity.env", other / ".github")
        (other / "project").write_text("routes")
        config = state / "projects.json"
        assert run("configure", str(other)) == str(config)
        assert set(json.loads(config.read_text())) == {"east/maps", "east/routes"}
    try:
        if multiple:
            assert run("--no-open") == page.as_uri() and not opened.exists()
        assert run() == page.as_uri() == opened.read_text().strip()
        assert "east map" in page.read_text() and "To do 1" in page.read_text()
        chart, history = page.read_text().split("<summary>2 finished</summary>")
        for n in (3, 4):
            assert f"p0n{n}" not in chart
            assert f'href="https://github.com/east/maps/issues/{n}"' in history
        if multiple:
            assert (
                "east/routes" in page.read_text() and "retrying" not in page.read_text()
            )
        gh.write_text("#!/bin/sh\nexit 1\n")
        assert run() == page.as_uri()
        assert opened.read_text().splitlines() == [page.as_uri()] * 2
        assert all(
            "synthetic-login" not in p.read_text()
            for p in state.iterdir()
            if p.is_file()
        )
    finally:
        run("stop")
    with (state / "watch.lock").open() as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)


def live_config(root: Path) -> Path:
    config = root / "projects.json"
    config.write_text(
        json.dumps(
            {
                name: {
                    "repo": f"{name}/maps",
                    "file": name,
                    "account": name,
                    "issues": [1],
                }
                for name in ("east", "west")
            }
        )
    )
    return config


def issue(name: str, number: int = 1) -> dict[str, object]:
    return dict(
        number=number,
        title=f"{name} map",
        state="open",
        labels=[],
        sub_issues_summary={"total": 0},
        issue_dependencies_summary={"total_blocked_by": 0},
        html_url=f"https://github.com/{name}/maps/issues/{number}",
    )


def github(name: str, path: str) -> dict[str, object]:
    return issue(name)


def live_run(
    root: Path,
    api: Callable[[str, str], object] = github,
    watch: bool = False,
    login: str | None = None,
) -> None:
    config = live_config(root)

    def gh(
        args: list[str], env: dict[str, str], capture_output: bool, timeout: int
    ) -> subprocess.CompletedProcess[bytes]:
        assert capture_output and timeout > 0 and "GITHUB_TOKEN" not in env
        assert "synthetic-" not in str(args)
        if args[1] == "auth":
            assert "GH_TOKEN" not in env and args[-2] == "--user"
            output = f"synthetic-{args[-1]}"
        else:
            name = env["GH_TOKEN"].removeprefix("synthetic-")
            path = args[4]
            assert path == "/user" or path.startswith(f"/repos/{name}/maps/issues/")
            if f'If-None-Match: "{name}"' in args:
                return subprocess.CompletedProcess(
                    args, 1, b"HTTP/2.0 304 Not Modified\r\n\r\n"
                )
            data = {"login": login or name} if path == "/user" else api(name, path)
            output = json.dumps(data)
            if "--include" in args:
                headers = data.get("headers", "") if isinstance(data, dict) else ""
                output = f"HTTP/2.0 200 OK\r\n{headers}\r\n\r\n{output}"
        return subprocess.CompletedProcess(
            args, 0, output.encode(), b"synthetic-diagnostic"
        )

    with (
        patch.dict(os.environ, GH_TOKEN="ambient", GITHUB_TOKEN="other"),
        patch.object(subprocess, "run", gh),
        patch.object(
            sys, "argv", [str(SCRIPT), str(config)] + (["--watch"] if watch else [])
        ),
    ):
        runpy.run_path(str(SCRIPT), run_name="__main__")


def test_account_isolation(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    live_run(tmp_path)
    assert (tmp_path / "status.html").exists()
    for name in ("east", "west"):
        assert (
            json.loads((tmp_path / name).read_text())["items"][0]["title"]
            == f"{name} map"
        )
    assert "synthetic-" not in str(capsys.readouterr())
    assert all("synthetic-" not in p.read_text() for p in tmp_path.iterdir())


def test_wrong_account(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    with pytest.raises(SystemExit):
        live_run(tmp_path, login="other")
    assert not (tmp_path / "east").exists()
    assert "synthetic-" not in str(capsys.readouterr())


def test_live_refresh(tmp_path: Path) -> None:
    cycle = 0

    def api(name: str, path: str) -> dict[str, object]:
        return dict(issue(name), state="closed" if cycle else "open")

    def tick(seconds: float) -> None:
        nonlocal cycle
        page = (tmp_path / "status.html").read_text()
        if cycle:
            assert "Done 2" in page
            assert (
                json.loads((tmp_path / "east").read_text())["items"][0]["status"]
                == "Done"
            )
            raise StopIteration
        assert "To do 2" in page
        assert 65 + seconds + 30 <= 120
        cycle += 1

    with (
        patch.object(time, "monotonic", side_effect=[0, 65, 80, 81]),
        patch.object(time, "sleep", tick),
        pytest.raises(StopIteration),
    ):
        live_run(tmp_path, api, watch=True)


def test_discover_members(tmp_path: Path) -> None:
    live_run(tmp_path)

    def api(name: str, path: str) -> object:
        if "/sub_issues?" in path:
            return [
                dict(
                    issue(name, 2), body="Private notes\r\nShort name: Draw <road>\r\n"
                ),
                dict(
                    issue(name, 3), issue_dependencies_summary={"total_blocked_by": 2}
                ),
            ]
        if "/dependencies/blocked_by?" in path:
            return [issue(name, 2), dict(issue(name, 4), state="closed")]
        return dict(issue(name), sub_issues_summary={"total": 2})

    live_run(tmp_path, api)
    items = json.loads((tmp_path / "west").read_text())["items"]
    assert [item["number"] for item in items] == [1, 2, 3]
    assert items[2]["waits_for"] == [2] and items[2]["completed_prerequisites"] == [4]
    assert "p1n2 --> p1n3" in (tmp_path / "status.mmd").read_text()
    assert "Draw &lt;road&gt;" in (tmp_path / "status.html").read_text()
    assert "Private notes" not in (tmp_path / "west").read_text()


def test_idle_parent_shows_only_remaining_acceptance_tasks(tmp_path: Path) -> None:
    def api(name: str, path: str) -> object:
        if "/sub_issues?" in path:
            return [dict(issue(name, 2), state="closed")]
        return dict(
            issue(name),
            sub_issues_summary={"total": 1},
            labels=[] if name == "east" else [{"name": "status:in-progress"}],
            body=f"## Acceptance criteria\r\n- [x] Built\r\n- [ ] Check <{name}>\r\n"
            "### More\n* [ ] Sign off\n## Notes\n- [ ] Private",
        )

    live_run(tmp_path, api)
    page = (tmp_path / "status.html").read_text()
    graph = (tmp_path / "status.mmd").read_text()
    assert "Can start 1" in page and "Being built 1" in page
    assert "Check &lt;east&gt;" in page and "Sign off" in graph
    assert (
        "Built" not in page and "Private" not in page and "Check &lt;west" not in page
    )
    assert "Private" not in (tmp_path / "east").read_text()


def test_stale_and_recovery(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    cycle = 0

    def api(name: str, path: str) -> dict[str, object]:
        if cycle == 1:
            if name == "east":
                raise subprocess.TimeoutExpired("gh", 10, stderr=b"synthetic-private")
            return dict(
                issue(name), headers="X-RateLimit-Remaining: 2", title="partial"
            )
        return dict(issue(name), state="closed" if cycle else "open")

    def tick(seconds: float) -> None:
        nonlocal cycle
        page = (tmp_path / "status.html").read_text()
        if cycle == 1:
            assert page.count("seconds old") == 2 and "partial" not in page
            assert "To do 2" in page
        if cycle == 2:
            assert "seconds old" not in page and "Done 2" in page
            raise StopIteration
        cycle += 1

    with patch.object(time, "sleep", tick), pytest.raises(StopIteration):
        live_run(tmp_path, api, watch=True)
    assert "synthetic-" not in str(capsys.readouterr())


def test_only_changed_blocked_comments(tmp_path: Path) -> None:
    reads = 0
    cycles = 0

    def api(name: str, path: str) -> object:
        nonlocal reads
        if "/comments?" in path:
            reads += 1
            return [{"body": "Do not save this."}, {"body": "Which map?"}]
        return dict(
            issue(name),
            labels=[{"name": "status:blocked"}],
            comments=2,
            updated_at="2026-01-01T00:00:00Z",
        )

    def tick(seconds: float) -> None:
        nonlocal cycles
        cycles += 1
        if cycles == 2:
            assert reads == 2
            raw = (tmp_path / "west").read_text()
            assert json.loads(raw)["items"][0]["owner_question"] == "Which map?"
            assert "Do not save" not in raw
            raise StopIteration

    with patch.object(time, "sleep", tick), pytest.raises(StopIteration):
        live_run(tmp_path, api, watch=True)


def test_conditional_budget(tmp_path: Path) -> None:
    charged = 0
    elapsed = 0.0

    def api(name: str, path: str) -> dict[str, object]:
        nonlocal charged
        charged += 1
        return dict(issue(name), headers=f'Etag: "{name}"')

    def tick(seconds: float) -> None:
        nonlocal elapsed
        elapsed += seconds
        if elapsed >= 600:
            assert charged == 2
            assert "To do 2" in (tmp_path / "status.html").read_text()
            raise StopIteration

    with patch.object(time, "sleep", tick), pytest.raises(StopIteration):
        live_run(tmp_path, api, watch=True)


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


def test_worker_status_is_live_and_project_local(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    config = tmp_path / "projects.json"
    settings = json.loads(config.read_text())
    settings["East"]["fleet"] = "fleet"
    config.write_text(json.dumps(settings))
    session = str(uuid.uuid4())
    for number in (4, 5):
        folder = tmp_path / "fleet" / "9" / str(number)
        folder.mkdir(parents=True)
        (folder / "id").write_text(session + "\n")
    with subprocess.Popen(
        [sys.executable, "-c", "import time; time.sleep(60)", "--session-id", session]
    ) as worker:
        try:
            page, graph = generate(command, tmp_path)
            assert "Being built 3" in page and "Done 2" in page
            assert "Being built · #5" in graph.split("subgraph p1")[0]
            assert "Waiting · #5" in graph.split("subgraph p1")[1]
        finally:
            worker.terminate()
    assert "Being built 2" in generate(command, tmp_path)[0]


def test_fleet_review_interruption_and_stale_evidence(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    config = tmp_path / "projects.json"
    settings = json.loads(config.read_text())
    settings["East"]["fleet"] = "fleet"
    config.write_text(json.dumps(settings))
    folder = tmp_path / "fleet/9"
    folder.mkdir(parents=True)
    evidence = folder / "activity.json"
    now = time.time()
    item = dict(state="interrupted", observed=now, last=now - 3, revision="abc1234")
    evidence.write_text(json.dumps({"2": item}))
    page, graph = generate(command, tmp_path)
    assert "Review interrupted" in page and "coordinator to investigate" in page
    assert "last activity" in page and "abc1234" in page
    east, west = graph.split("subgraph p1")
    assert "In review" in east and "Review interrupted" in east
    assert "Review interrupted" not in west
    evidence.write_text(json.dumps({"2": dict(item, observed=now - 120)}))
    page, _ = generate(command, tmp_path)
    assert "Activity unknown" in page and "Review interrupted" not in page


@pytest.mark.parametrize("cached", [False, True])
def test_local_alert_without_remote_node(tmp_path: Path, cached: bool) -> None:
    config = tmp_path / "projects.json"
    identity = {"repo": "example/maps", "issues": "auto"}
    config.write_text(
        json.dumps({"East": dict(identity, file="issues.json", fleet="fleet")})
    )
    if cached:
        (tmp_path / "issues.json").write_text(
            json.dumps(
                {
                    "managed_by": "agent-delivery-harness",
                    "items": [],
                    "source": identity,
                }
            )
        )
    folder = tmp_path / "fleet/9"
    folder.mkdir(parents=True)
    (folder / "activity.json").write_text(
        json.dumps({"42": dict(state="interrupted", observed=time.time())})
    )
    report = runpy.run_path(str(SCRIPT))
    with patch.object(report["source"], "read", side_effect=OSError("offline")):
        report["render"](config, *report["refresh"](config, {}, {}, True))
    page = (tmp_path / "status.html").read_text()
    assert "Review interrupted" in page and "East #42" in page
    assert "No open work" not in page and "Stage unavailable" in page


def test_review_stage_survives_dependency_and_interruption(tmp_path: Path) -> None:
    config = tmp_path / "projects.json"
    config.write_text(json.dumps({"East": {"file": "issues.json", "fleet": "fleet"}}))
    item = {"number": 42, "title": "Map", "status": "In review", "waits_for": [18]}
    (tmp_path / "issues.json").write_text(
        json.dumps({"managed_by": "agent-delivery-harness", "items": [item]})
    )
    folder = tmp_path / "fleet/9"
    folder.mkdir(parents=True)
    (folder / "activity.json").write_text(
        json.dumps({"42": dict(state="interrupted", observed=time.time())})
    )
    page, graph = generate([sys.executable, str(SCRIPT), str(config)], tmp_path)
    for output in (page, graph):
        assert "Review interrupted" in output and "Waits for" in output
        assert "In review" in output


def test_fleet_refreshes_before_next_remote_poll(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    settings = {"East": {"file": "East", "fleet": "fleet"}}
    (tmp_path / "projects.json").write_text(json.dumps(settings))
    folder = tmp_path / "fleet/9"
    folder.mkdir(parents=True)
    evidence = folder / "activity.json"
    evidence.write_text(
        json.dumps({"2": dict(state="reviewing", observed=time.time())})
    )
    ticks: list[float] = []

    def tick(seconds: float) -> None:
        page = (tmp_path / "status.html").read_text()
        if ticks:
            assert "Review interrupted" in page
            raise StopIteration
        poll = runpy.run_path(str(SCRIPT.parents[1] / "fleet/activity"))["POLL"]
        reload = re.search(r'http-equiv="refresh" content="(\d+)"', page)
        assert reload and poll + seconds + int(reload[1]) <= 60
        assert "Reviewing" in page
        evidence.write_text(
            json.dumps({"2": dict(state="interrupted", observed=time.time())})
        )
        ticks.append(seconds)

    with (
        patch.object(sys, "argv", [*command[1:], "--watch"]),
        patch.object(time, "sleep", tick),
        pytest.raises(StopIteration),
    ):
        runpy.run_path(str(SCRIPT), run_name="__main__")


def families(root: Path) -> list[str]:
    command = fixture(root)
    config = root / "projects.json"
    config.write_text(json.dumps({"Maps": {"file": "East"}}))
    items = []
    for n in range(1, 10):
        parent = {2: 1, 3: 1, 5: 4, 6: 4, 8: 7, 9: 7}.get(n)
        items.append(
            dict(
                number=n,
                title=f"Route {n}",
                url=f"https://example.org/issues/{n}",
                parent=f"https://example.org/issues/{parent}" if parent else "",
                status="To do" if n in (4, 6, 7) else "Done",
                waits_for=[5] if n == 6 else [],
                completed_prerequisites=[8] if n == 6 else [],
            )
        )
    (root / "East").write_text(
        json.dumps({"managed_by": "agent-delivery-harness", "items": items})
    )
    return command


def test_active_families_and_archive(tmp_path: Path) -> None:
    page, graph = generate(families(tmp_path), tmp_path)
    chart, history = page.split("<details>")
    assert "<summary>3 finished</summary>" in history
    for n in range(1, 4):
        assert f'href="https://example.org/issues/{n}"' in history
        assert f"p0n{n}" not in chart + graph
    for n in range(4, 10):
        assert f'id="p0n{n}"' in chart and f"p0n{n}" in graph
        assert f"Route {n}" not in history
    assert 'id="p0n5" style="--ink:var(--cp-success)' in chart
    assert "Can start · #7" in graph and "Waiting · #4" in graph


def test_frame_arrows(tmp_path: Path) -> None:
    page, graph = generate(families(tmp_path), tmp_path)
    svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[0])
    arrows = {e.attrib["aria-label"] for e in svg.findall("polyline")}
    assert arrows == {
        f"p0n{s} --> p0n{t}"
        for s, t in [(5, 4), (6, 4), (5, 6), (8, 6), (8, 7), (9, 7)]
    }
    assert all(edge in graph for edge in arrows)
    ports: dict[str, list[int]] = {}
    for edge in svg.findall("polyline"):
        source, target = edge.attrib["aria-label"].split(" --> ")
        ports.setdefault(source, []).append(int(edge.attrib["data-phone-start"]))
        ports.setdefault(target, []).append(int(edge.attrib["data-phone-end"]))
    for positions in ports.values():
        assert all(abs(a - b) >= 12 for a, b in combinations(positions, 2))
    boxes = {g.attrib["id"]: g[0].attrib for g in svg.findall("g")}
    for parent in (4, 7):
        assert f'subgraph p0f{parent}["Route {parent}"]' in graph
        frame = boxes[f"p0f{parent}"]
        end = boxes[f"p0n{parent}"]
        for n in range(4, 10):
            box = boxes[f"p0n{n}"]
            inside = (
                int(frame["y"]) < int(box["y"]) < int(frame["y"]) + int(frame["height"])
            )
            assert inside == (parent <= n <= parent + 2)
            if inside and n != parent:
                assert int(box["x"]) < int(end["x"])


def test_same_graph(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    page, graph = generate(command, tmp_path)
    assert generate(command, tmp_path) == (page, graph)
    for i, project in enumerate(("East", "West")):
        svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[i])
        assert project in "".join(svg.itertext())
        for n, status in enumerate(
            ["Being built", "In review", "Needs you", "Done", "Waiting"], 1
        ):
            key = f"p{i}n{n}"
            node = svg.find(f".//g[@id='{key}']")
            if status == "Done":
                assert node is None and key not in graph
                assert f'href="https://example.org/{project}/issues/{n}"' in page
                continue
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
        boxes = {
            g.attrib["id"]: tuple(
                int(g[0].attrib[k]) for k in ("x", "y", "width", "height")
            )
            for g in svg.findall("g")
        }
        assert len(boxes) == (16 if "East" in markup else 20)
        assert "textLength" not in markup and int(svg.attrib["height"]) < 600
        for (x, y, w, h), (a, b, c, d) in combinations(boxes.values(), 2):
            assert x + w < a or a + c < x or y + h < b or b + d < y
        ports: set[tuple[int, ...]] = set()
        segments: list[tuple[int, int, int, int]] = []
        for edge in svg.findall(".//polyline"):
            points = [
                tuple(map(int, p.split(","))) for p in edge.attrib["points"].split()
            ]
            source, target = edge.attrib["aria-label"].split(" --> ")
            x, y, w, h = boxes[source]
            a, b, _, d = boxes[target]
            assert points[0][0] == x + w < a == points[-1][0]
            assert y < points[0][1] < y + h and b < points[-1][1] < b + d
            ports.update((points[0], points[-1]))
            for (u, v), (s, t) in zip(points, points[1:]):
                assert u == s or v == t
                left, right = sorted((u, s))
                top, bottom = sorted((v, t))
                for x, y, w, h in boxes.values():
                    assert right <= x or left >= x + w or bottom <= y or top >= y + h
                for start, end, low, high in segments:
                    assert right < start or left > end or bottom < low or top > high
            segments.extend(
                (min(u, s), max(u, s), min(v, t), max(v, t))
                for (u, v), (s, t) in zip(points, points[1:])
            )
        assert len(ports) == 6 and len(svg.findall("polyline")) == 3


def test_forks_and_joins(tmp_path: Path) -> None:
    command = fixture(tmp_path, 16)
    deps = {
        2: [1],
        3: [2],
        4: [2],
        5: [2],
        6: [3, 4, 5],
        7: [6],
        8: [4, 7],
        9: [6],
        10: [9],
        11: [9],
        12: [10, 11],
        13: [8, 12],
    }
    for project in ("East", "West"):
        path = tmp_path / project
        data = json.loads(path.read_text())
        for item in data["items"]:
            n = item["number"]
            item["waits_for"] = deps.get(n, [])
            if n < 8:
                item["status"] = "Done"
        path.write_text(json.dumps(data))
    page, _ = generate(command, tmp_path)
    for i, markup in enumerate(re.findall(r"<svg .*?</svg>", page, re.S)):
        svg = ET.fromstring(markup)
        assert int(svg.attrib["height"]) < 540
        positions = {g.attrib["id"]: int(g[0].attrib["x"]) for g in svg.findall("g")}
        assert len({positions[f"p{i}n{n}"] for n in (3, 4, 5)}) == 1
        assert {e.attrib["aria-label"] for e in svg.findall("polyline")} == {
            f"p{i}n{s} --> p{i}n{t}" for t, sources in deps.items() for s in sources
        }
        for edge in svg.findall("polyline"):
            source, target = edge.attrib["aria-label"].split(" --> ")
            assert positions[source] < positions[target]


def test_preserve_report_template(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    for name in ("status_report", "project_status", "status_core", "status.html"):
        shutil.copy(SCRIPT.with_name(name), tmp_path)
    command[1] = str(tmp_path / SCRIPT.name)
    result = subprocess.run(command, capture_output=True, text=True)
    assert result.returncode and "tool directory" in result.stderr
    assert not (tmp_path / "status.mmd").exists()
    assert (tmp_path / "status.html").read_bytes() == SCRIPT.with_name(
        "status.html"
    ).read_bytes()


def test_preserve_other_files(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    existing = tmp_path / "status.html"
    existing.write_text("Other report")
    assert subprocess.run(command, check=False).returncode != 0
    assert existing.read_text() == "Other report"


def test_owner_groups(tmp_path: Path) -> None:
    page, graph = generate(fixture(tmp_path), tmp_path)
    chart, owner, active, waiting, done = re.split(
        r"<h2>(?:Needs you|Being built|Waiting, and for what)</h2>|<summary>2 finished</summary>",
        page,
    )
    header = chart.split("<main>")[0]
    for status in ("Done", "Being built", "In review", "Waiting", "Needs you"):
        assert f"{status} 2" in header
    updated = max(
        (tmp_path / file).stat().st_mtime for file in ("East", "West", "projects.json")
    )
    assert time.strftime("%Y-%m-%d %H:%M", time.localtime(updated)) in header
    assert "<svg " in chart and "Choose a scale" in owner and "Choose a scale" in graph
    assert "<strong>Task 3</strong>" in owner and "Review maps" in active
    assert "Task 5" in waiting and "Read maps" in waiting and "Review maps" in waiting
    assert "Task 4" in done and "Task 5" not in owner
    assert "prefers-color-scheme: dark" in page and 'html[data-theme="dark"]' in page


def test_title_fits_two_lines_unless_named(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    path = tmp_path / "East"
    data = json.loads(path.read_text())
    for item in data["items"]:
        item["title"] = "Show road closures along the route before starting navigation"
    path.write_text(json.dumps(data))
    page, graph = generate(command, tmp_path)
    svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[0])
    lines = svg.findall(".//g[@id='p0n3']/text[@class='name']")
    assert len(lines) == 2 and (lines[0].text or "").startswith("Show road")
    assert "navigation" not in page + graph and "Read maps" in graph


def test_synced_completed_dependency(tmp_path: Path) -> None:
    from project_status_fixture import _fake_environment, _fake_gh

    command = fixture(tmp_path)
    issue = dict(
        number=41,
        title="Print",
        body="Short name: Print route",
        state="open",
        html_url="example/issues/41",
        labels=[{"name": "status:todo"}],
    )
    blockers = [dict(number=4, state="closed", html_url="example/issues/4")]
    env = _fake_environment(tmp_path, _fake_gh(tmp_path, issue, blockers))
    subprocess.run(
        [
            sys.executable,
            str(SCRIPT.with_name("project_status")),
            "sync",
            "--tool",
            "text-file",
            "--repo",
            "example/project",
            "--file",
            str(tmp_path / "East"),
            "--issue",
            "41",
        ],
        env=env,
        check=True,
    )
    page, graph = generate(command, tmp_path)
    assert "p0n4 --> p0n41" in graph and "p0n4 --&gt; p0n41" in page
    assert "Print route" in graph
    config = tmp_path / "projects.json"
    settings = json.loads(config.read_text())
    settings["East"]["names"]["41"] = "Print atlas"
    config.write_text(json.dumps(settings))
    assert "Print atlas" in generate(command, tmp_path)[1]


def test_blocked_question_from_issue(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    question = "Print <maps> & routes?"
    extract = runpy.run_path(str(SCRIPT)).get("owner_question")
    assert callable(extract)
    assert extract("Owner question: Print now?", []) == "Print now?"
    comments = [{"body": "Old choice?"}, {"body": f"On hold. {question}\nDetails."}]
    path = tmp_path / "East"
    data = json.loads(path.read_text())
    data["items"][2].update(
        owner_question=extract("Print now?", comments), waits_for=[1]
    )
    data["items"][4].update(status="Blocked")
    path.write_text(json.dumps(data))
    page, graph = generate(command, tmp_path)
    owner = page.split("<h2>Needs you</h2>")[1].split("</article>")[0]
    assert "Print &lt;maps&gt; &amp; routes?" in owner
    assert "Waits for Read maps (#1)" in owner and "East #5" not in owner
    assert "Print #60;maps#62; #38; routes#63;" in graph
    assert "Choose a scale" not in graph.split("subgraph p1")[0]


def test_loop_preserves_owner_questions(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    for project in ("East", "West"):
        path = tmp_path / project
        data = json.loads(path.read_text())
        data["items"][2]["waits_for"] = [5]
        data["items"][4]["waits_for"] = [3]
        if project == "East":
            data["items"][2]["owner_question"] = "Print now?"
        path.write_text(json.dumps(data))
    page, graph = generate(command, tmp_path)
    owner = page.split("<h2>Needs you</h2>")[1].split("</article>")[0]
    assert "Print now?" in owner and "Choose a scale" in owner
    assert "Print now#63;" in graph and "Choose a scale" in graph
    assert "Dependency loop" in graph and "Needs you 2" in page


def test_owner_action_with_open_dependency(tmp_path: Path) -> None:
    command = fixture(tmp_path)
    path = tmp_path / "East"
    data = json.loads(path.read_text())
    data["items"][2]["waits_for"] = [1]
    path.write_text(json.dumps(data))
    page, _ = generate(command, tmp_path)
    owner = page.split("<h2>Needs you</h2>")[1].split("</article>")[0]
    assert "East #3" in owner and owner.count("Choose a scale") == 2
    assert "Needs you 2" in page and "p0n1 --&gt; p0n3" in page
    assert "Waits for Read maps (#1)" in owner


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
