"""Preview an edited day story or render it with local history and speech."""

import argparse
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any

import build_video
import day_frames
from day_history import UNKNOWN, snapshot


def moments(history: dict[str, Any]) -> list[str]:
    start, end = history["start"], history["end"]
    times = sorted(
        {start, end, *(e["at"] for e in history["events"] if start < e["at"] < end)}
    )
    if len(times) <= 16:
        return times
    return [times[i * (len(times) - 1) // 15] for i in range(16)]


def recap(history: dict[str, Any], story: str) -> dict[str, Any]:
    lines = story.strip().splitlines()
    if (
        len(lines) != 2
        or any(c.isnumeric() or c in "/\\<>[]" for c in story)
        or any(line.strip().startswith("-") for line in lines)
    ):
        raise ValueError(
            "Write two lines of plain prose without numbers, paths or markup"
        )
    final = snapshot(history, history["end"])
    totals = [
        f"New issues: {final['new']}",
        f"Finished issues: {final['finished']}",
        f"Merged pull requests: {len(final['merges'])}",
        f"Releases: {len(final['releases'])}",
    ]
    help_items = []
    for role in ("human", "coordinator"):
        count = final["help"][role]
        if count != UNKNOWN and (type(count) is not int or count < 0):
            raise ValueError("Invalid help count")
        help_items.append(f"{role.capitalize()} help: {count}")
    slides = [
        dict(layout="title", heading="A day of work", narration=lines[0]),
        dict(layout="title", heading="Work over time", narration=lines[1]),
    ]
    for heading, items in [
        ("What changed", totals),
        ("When help was needed", help_items),
    ]:
        slides.append(
            dict(
                layout="list",
                heading=heading,
                items=items,
                narration=". ".join(items) + ".",
            )
        )
    return build_video.validate_deck(
        dict(kind="summary", title="Your day in review", slides=slides)
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("history", type=Path)
    parser.add_argument("story", type=Path)
    parser.add_argument(
        "--output", type=Path, help="New local MP4; omit to preview text"
    )
    args = parser.parse_args()
    try:
        history = json.loads(args.history.read_text(encoding="utf-8"))
        deck = recap(history, args.story.read_text(encoding="utf-8"))
        text = "".join(slide["narration"] + "\n" for slide in deck["slides"])
        if not args.output:
            print(text, end="")
            return
        output = args.output.expanduser()
        transcript = output.with_suffix(".txt")
        if output.suffix != ".mp4" or transcript.exists() or output.is_symlink():
            parser.error("Choose a new .mp4 and matching .txt name")
        with TemporaryDirectory() as temp:
            frames = Path(temp) / "frames"
            day_frames.render(history, moments(history), frames)
            build_video.build_video(
                deck,
                output,
                *build_video.tools(),
                captions_only=False,
                motion={2: sorted(frames.glob("*.png"))},
                require_speech=True,
            )
            with transcript.open("x", encoding="utf-8") as stream:
                stream.write(text)
    except (OSError, KeyError, TypeError, ValueError, build_video.BuildError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
