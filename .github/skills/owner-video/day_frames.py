"""Render selected day_history moments with the local status report."""

import argparse
import json
import runpy
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any

import build_video
from day_history import UNKNOWN, snapshot, utc

REPORT = runpy.run_path(
    str(Path(__file__).resolve().parents[3] / "scripts/lifecycle/status_report")
)
# Keep the recorded labels: a historical block need not mean an owner action.
REPORT["COLORS"].update(
    {"In progress": "warning", "Blocked": "accent", UNKNOWN: "text-soft"}
)


def page(history: dict[str, Any], at: str) -> str:
    frame = snapshot(history, at)
    issues = frame["issues"]
    aliases = {repo: f"P{i}" for i, repo in enumerate(history["repos"], 1)}
    for event in history["events"]:
        if event["kind"] in ("ParentIssueAdded", "BlockedByAdded"):
            aliases.setdefault(event["value"].rsplit("#", 1)[0], f"P{len(aliases) + 1}")
    changed = {
        event["subject"]
        for event in history["events"]
        if history["start"] <= event["at"] <= at and event["subject"] in issues
    }
    keys = [k for k, item in issues.items() if item["status"] != "Done" or k in changed]
    # Include completed prerequisites and links outside the selected projects.
    ids = {key: i for i, key in enumerate(keys, 1)}
    for key in keys:
        item = issues.get(key)
        if not item:
            continue
        for link in [item["parent"], *item["blockers"]]:
            if link and link not in ids:
                ids[link] = len(ids) + 1
                keys.append(link)
    nodes = {}
    for key in keys:
        repo, number = key.rsplit("#", 1)
        alias = aliases[repo]
        item = issues.get(key, {})
        title = item.get("title", "").strip()
        if "/" in title or "\\" in title:
            raise ValueError("Use replacement titles without paths")
        name = f"{alias} {title}".strip()
        if parent := item.get("parent"):
            project, n = parent.rsplit("#", 1)
            name += f" parent {aliases[project]}#{int(n)}"
        nodes[ids[key]] = REPORT["Node"](
            int(number),
            name,
            item.get("status", UNKNOWN),
            [ids[b] for b in item.get("blockers", [])],
            [],
        )
    nodes = REPORT["dependency_order"](nodes, mark_cycles=False)
    chart = (
        REPORT["diagram"](
            "Arrows point from blockers to dependent issues", "d", nodes, []
        )
        if nodes
        else "<h2>No work yet</h2>"
    )
    clock = at.replace("T", " ").replace("Z", " UTC")
    totals = f"New {frame['new']} · Finished {frame['finished']}"
    template: str = REPORT["TEMPLATE"]
    return (
        template.replace('<meta http-equiv="refresh" content="30">', "")
        .replace(
            "</style>",
            """
        body {max-width:none; font-size:30px}
        aside, p {font-size:42px; font-weight:600; font-variant-numeric:tabular-nums}
        h2 {font-size:30px}
        section {text-align:center}
        svg {width:100%; height:760px}
        </style>""",
        )
        .replace("Updated <!--updated--> · Arrows point to the work that waits.", clock)
        .replace("<!--totals-->", totals)
        .replace("<!--charts-->", chart)
    )


def render(
    history: dict[str, Any], times: list[str], output: Path, html: bool = False
) -> None:
    browser = "" if html else build_video.locate_browser()
    output.mkdir(parents=True)
    with TemporaryDirectory() as temp:
        work = Path(temp).resolve()
        for i, instant in enumerate(times):
            source = (output if html else work) / f"{i:04}.html"
            source.write_text(page(history, utc(instant)), encoding="utf-8")
            if html:
                continue
            image = work / f"{i:04}.png"
            build_video.run_checked(
                build_video.browser_command(
                    browser,
                    work / "profile",
                    f"--window-size={build_video.OUTPUT_WIDTH},{build_video.OUTPUT_HEIGHT}",
                    "--force-device-scale-factor=1",
                    f"--screenshot={image}",
                    source.as_uri(),
                ),
                f"Frame {i}",
            )
            if not image.exists() or image.stat().st_size < 5000:
                raise ValueError(f"Frame {i} is empty")
            (output / image.name).write_bytes(image.read_bytes())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("history", type=Path)
    parser.add_argument("--at", action="append", required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument(
        "--html", action="store_true", help="Keep inspectable pages instead of PNGs"
    )
    args = parser.parse_args()
    try:
        render(
            json.loads(args.history.read_text(encoding="utf-8")),
            args.at,
            args.output,
            args.html,
        )
    except (ValueError, KeyError, OSError, build_video.BuildError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
