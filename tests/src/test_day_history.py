"""Invented GitHub responses and independently specified recap snapshots."""

import json
import os
import re
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree as ET


COMMAND = (
    Path(__file__).resolve().parents[2] / ".github/skills/owner-video/day_history.py"
)
ONE = "demo/one#1"
TWO = "demo/two#1"


def at(hour: int) -> str:
    return f"2025-01-01T{hour:02}:00:00Z"


def page(*nodes: object, cursor: str | None = None) -> dict[str, object]:
    return {
        "nodes": nodes,
        "pageInfo": {"hasNextPage": bool(cursor), "endCursor": cursor},
    }


def event(kind: str, hour: int, **fields: object) -> dict[str, object]:
    return {"__typename": kind + "Event", "createdAt": at(hour), **fields}


def collect(tmp_path: Path, broken: bool = False) -> subprocess.CompletedProcess[str]:
    ref = {"repository": {"nameWithOwner": "demo/one"}, "number": 1}
    first = page(
        event("Labeled", 1, label={"name": "status:in-progress"}),
        event("Labeled", 4, label={"name": "status:in-review"}),
        event("Unlabeled", 4, label={"name": "status:in-progress"}),
        cursor="more",
    )
    second = page(
        event("ParentIssueAdded", 3, parent=ref),
        event("BlockedByAdded", 5, blockingIssue=ref),
        event("Labeled", 5, label={"name": "status:blocked"}),
        event("BlockedByRemoved", 7, blockingIssue=ref),
    )
    responses: dict[str, object] = {}
    for name, timeline, hour in [("one", first, 0), ("two", second, 3)]:
        issue = {
            "id": name,
            "number": 1,
            "createdAt": at(hour),
            "title": "PRIVATE",
            "timelineItems": timeline,
        }
        responses[name] = {
            "issues": page(issue),
            "pullRequests": page({"number": 8, "mergedAt": at(6)})
            if name == "one"
            else page(),
            "releases": page({"tagName": "v1", "publishedAt": at(7), "isDraft": False})
            if name == "one"
            else page(),
        }
    responses["more"] = {
        "timelineItems": None
        if broken
        else page(
            event(
                "Closed", 6, closer={"__typename": "PullRequest", **ref, "number": 8}
            ),
            event("Reopened", 8),
            event("Closed", 9),
        )
    }
    gh = tmp_path / "gh"
    gh.write_text(
        "#!/usr/bin/env python3\n"
        "import json,sys\n"
        f"data = json.loads({json.dumps(responses)!r})\n"
        "key = next(k for k in data if 'name='+k in sys.argv or 'cursor='+k in sys.argv)\n"
        "print(json.dumps({'data':{'node' if key=='more' else 'repository': data[key]}}))\n"
    )
    gh.chmod(0o755)
    return subprocess.run(
        [
            sys.executable,
            str(COMMAND),
            "--repo",
            "demo/one",
            "--repo",
            "demo/two",
            "--start",
            at(2),
            "--end",
            at(8),
            "--human",
            "0",
            "--name",
            ONE + "=Build",
        ],
        env={**os.environ, "PATH": f"{tmp_path}{os.pathsep}{os.environ['PATH']}"},
        capture_output=True,
        text=True,
        timeout=15,
    )


def test_replay(tmp_path: Path) -> None:
    result = collect(tmp_path)
    assert result.returncode == 0, result.stderr
    assert "PRIVATE" not in result.stdout
    history = tmp_path / "history.json"
    history.write_text(result.stdout)
    for hour, status, other, finished, merges, releases in [
        (2, "In progress", None, 0, 0, 0),
        (3, "In progress", "not recorded", 0, 0, 0),
        (4, "In review", "not recorded", 0, 0, 0),
        (5, "In review", "Blocked", 0, 0, 0),
        (6, "Done", "Blocked", 1, 1, 0),
        (7, "Done", "Blocked", 1, 1, 1),
        (8, "In review", "Blocked", 1, 1, 1),
    ]:
        frame = json.loads(
            subprocess.check_output(
                [
                    sys.executable,
                    str(COMMAND),
                    "--history",
                    str(history),
                    "--at",
                    at(hour),
                ]
            )
        )
        issues = frame["issues"]
        assert frame["at"] == at(hour)
        assert issues[ONE]["title"] == "Build"
        assert issues[ONE]["status"] == status, hour
        assert frame["new"] == int(other is not None)
        assert frame["finished"] == finished
        assert len(frame["merges"]) == merges
        assert len(frame["releases"]) == releases
        if other:
            assert issues[TWO]["status"] == other, hour
            assert issues[TWO]["parent"] == ONE
            assert issues[TWO]["blockers"] == ([ONE] if 5 <= hour < 7 else [])
        else:
            assert TWO not in issues
        if hour == 6:
            assert issues[ONE]["pull_request"] == "demo/one#8"
    assert frame["help"] == {"human": 0, "coordinator": "not recorded"}


def test_frame_sequence(tmp_path: Path) -> None:
    result = collect(tmp_path)
    assert result.returncode == 0, result.stderr
    history = tmp_path / "history.json"
    history.write_text(result.stdout)
    frames = tmp_path / "frames"
    command = [
        sys.executable,
        str(COMMAND.with_name("day_frames.py")),
        str(history),
        "--output",
        str(frames),
        "--html",
    ]
    for hour in range(2, 9):
        command.extend(["--at", at(hour)])
    rendered = subprocess.run(command, capture_output=True, text=True)
    assert rendered.returncode == 0, rendered.stderr
    for i, hour in enumerate(range(2, 9)):
        page = (frames / f"{i:04}.html").read_text()
        assert all(
            s not in page for s in ("demo/", "PRIVATE", str(tmp_path), "file://")
        )
        assert f"2025-01-01 {hour:02}:00:00 UTC" in page
        assert f"New {int(hour >= 3)} · Finished {int(hour >= 6)}" in page
        svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[0])
        cards = [
            [text.text for text in node.findall("text")] for node in svg.findall("g")
        ]
        state = "In progress" if hour < 4 else "Done" if hour in (6, 7) else "In review"
        expected = [["P1 Build", state, "#1"]]
        if hour >= 3:
            expected.append(
                ["P2 parent P1#1", "not recorded" if hour < 5 else "Blocked", "#1"]
            )
        assert cards == expected, hour
        assert [edge.get("class") for edge in svg.findall("polyline")] == {
            5: ["open"],
            6: ["done"],
        }.get(hour, []), hour


def test_later_blocker_appears_left_of_dependent(tmp_path: Path) -> None:
    history = json.loads(collect(tmp_path).stdout)
    history["events"].append(
        dict(at=at(8), subject=ONE, kind="BlockedByAdded", value=TWO)
    )
    source = tmp_path / "history.json"
    source.write_text(json.dumps(history))
    output = tmp_path / "frames"
    subprocess.run(
        [
            sys.executable,
            str(COMMAND.with_name("day_frames.py")),
            str(source),
            "--at",
            at(8),
            "--output",
            str(output),
            "--html",
        ],
        check=True,
    )
    page = (output / "0000.html").read_text()
    svg = ET.fromstring(re.findall(r"<svg .*?</svg>", page, re.S)[0])
    positions = {}
    for card in svg.findall("g"):
        rect = card.find("rect")
        assert rect is not None
        positions[card.findtext("text")] = int(rect.attrib["x"])
    assert positions["P2 parent P1#1"] < positions["P1 Build"]


def test_missing_timeline_is_not_empty_history(tmp_path: Path) -> None:
    result = collect(tmp_path, broken=True)
    assert result.returncode and not result.stdout
    assert "timelineItems" in result.stderr


def test_edited_recap(tmp_path: Path) -> None:
    result = collect(tmp_path)
    assert result.returncode == 0, result.stderr
    history = tmp_path / "history.json"
    history.write_text(result.stdout)
    story = tmp_path / "story.txt"
    story.write_text("Work moved into review.\nA task was blocked.")
    command = [
        sys.executable,
        str(COMMAND.with_name("day_recap.py")),
        str(history),
        str(story),
    ]
    preview = subprocess.run(command, text=True, capture_output=True)
    assert preview.returncode == 0, preview.stderr
    assert "A task was blocked." in preview.stdout
    story.write_text("Work moved into review.\nThe team reopened the build task.")
    edited = subprocess.check_output(command, text=True)
    assert edited.splitlines() == [
        "Work moved into review.",
        "The team reopened the build task.",
        "New issues: 1. Finished issues: 1. Merged pull requests: 1. Releases: 1.",
        "Human help: 0. Coordinator help: not recorded.",
    ]
    if os.environ.get("DAY_RECAP_MEDIA") == "1":
        video = tmp_path / "day.mp4"
        subprocess.run([*command, "--output", str(video)], check=True)
        assert video.with_suffix(".txt").read_text() == edited
        srt = video.with_suffix(".srt").read_text()
        cues = srt.strip().split("\n\n")
        assert [" ".join(c.splitlines()[2:]) for c in cues] == edited.splitlines()
        probe = json.loads(
            subprocess.check_output(
                [
                    "ffprobe",
                    "-v",
                    "error",
                    "-show_format",
                    "-show_streams",
                    "-of",
                    "json",
                    str(video),
                ]
            )
        )
        assert {s["codec_type"] for s in probe["streams"]} == {"audio", "video"}
        duration = float(probe["format"]["duration"])
        assert 0 < duration <= 180
        start, end = cues[1].splitlines()[1].replace(",", ".").split(" --> ")
        pictures = subprocess.check_output(
            [
                "ffmpeg",
                "-v",
                "error",
                "-ss",
                start,
                "-to",
                end,
                "-i",
                str(video),
                "-vf",
                "fps=1,scale=160:90",
                "-pix_fmt",
                "gray",
                "-f",
                "rawvideo",
                "-",
            ]
        )
        size = 160 * 90
        assert len(pictures) >= 7 * size
        assert (
            sum(abs(a - b) for a, b in zip(pictures[:size], pictures[-size:])) > 10000
        )
        print(f"Synthetic narrated recap: {duration}s, {len(cues)} cues")
    story.write_text("Work moved into review.\nSee /private/example for 99 tasks.")
    rejected = subprocess.run(command, text=True, capture_output=True)
    assert rejected.returncode and not rejected.stdout
