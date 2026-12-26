#!/usr/bin/env python3
"""Build a short, local owner video from a small JSON deck."""

from __future__ import annotations

import argparse
import array
import importlib
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import urllib.error
import urllib.request
import xml.sax.saxutils
from pathlib import Path
from typing import Any, NoReturn


WIDTH = 1280
HEIGHT = 720
OUTPUT_WIDTH = 1920
OUTPUT_HEIGHT = 1080
FPS = 25
SAMPLE_RATE = 24000
MAX_SECONDS = 120
BACKGROUND = "#f4efe4"
INK = "#1d2a3a"
RED = "#d8432b"
TEAL = "#1f7a8c"
GOLD = "#e0a526"
PURPLE = "#6a4c93"
MUTED = "#5b6572"
PAPER = "#fffdf8"
MODEL_URL = (
    "https://github.com/thewh1teagle/kokoro-onnx/releases/download/"
    "model-files-v1.1/kokoro-v1.0.onnx"
)
VOICES_URL = (
    "https://github.com/thewh1teagle/kokoro-onnx/releases/download/"
    "model-files-v1.1/voices-v1.0.bin"
)


class BuildError(Exception):
    """A user-actionable video build failure."""


def fail(message: str) -> NoReturn:
    raise BuildError(message)


def words(value: Any, label: str, max_chars: int = 150) -> str:
    if not isinstance(value, str) or not value.strip():
        fail(f"{label} must be a non-empty string.")
    value = " ".join(value.split())
    if len(value) > max_chars:
        fail(f"{label} is too long; shorten it to {max_chars} characters.")
    return value


def wrapped(value: str, width: int, max_lines: int, label: str) -> list[str]:
    lines = textwrap.wrap(
        value,
        width=width,
        break_long_words=False,
        break_on_hyphens=False,
    )
    if not lines or len(lines) > max_lines:
        fail(f"{label} does not fit its picture; shorten the text.")
    return lines


def text_items(value: Any, label: str, minimum: int, maximum: int) -> list[str]:
    if not isinstance(value, list) or not minimum <= len(value) <= maximum:
        fail(f"{label} needs {minimum} to {maximum} entries.")
    return [words(item, label, 52) for item in value]


def group_items(
    value: Any, label: str, minimum: int, maximum: int
) -> list[dict[str, Any]]:
    if not isinstance(value, list) or not minimum <= len(value) <= maximum:
        fail(f"{label} needs {minimum} to {maximum} groups.")
    groups: list[dict[str, Any]] = []
    for item in value:
        if not isinstance(item, dict):
            fail(f"Every {label[:-1]} must be an object.")
        group_title = words(item.get("title"), f"{label} title", 18)
        group_text = text_items(item.get("items"), f"{label} items", 1, 3)
        groups.append({"title": group_title, "items": group_text})
    return groups


def validate_deck(raw: Any) -> dict[str, Any]:
    if not isinstance(raw, dict):
        fail("The input must be a JSON object.")
    if raw.get("kind") not in {"plan", "summary"}:
        fail("Set kind to 'plan' or 'summary'.")
    deck = dict(raw)
    deck["title"] = words(raw.get("title"), "title", 54)
    slides = raw.get("slides")
    if not isinstance(slides, list) or not 1 <= len(slides) <= 16:
        fail("Add between 1 and 16 slides.")
    validated: list[dict[str, Any]] = []
    layouts = {
        "title",
        "list",
        "groups",
        "sequence",
        "parallel",
        "steps",
        "decision",
        "numbers",
    }
    for index, value in enumerate(slides, start=1):
        if not isinstance(value, dict):
            fail(f"Slide {index} must be a JSON object.")
        slide = dict(value)
        layout = slide.get("layout")
        if layout not in layouts:
            fail(f"Slide {index} has an unknown layout.")
        slide["narration"] = words(
            slide.get("narration"), f"Slide {index} narration", 150
        )
        wrapped(slide["narration"], 65, 2, "narration")
        if layout == "title":
            slide["heading"] = words(slide.get("heading"), "title heading", 40)
            if "subtitle" in slide:
                slide["subtitle"] = words(slide["subtitle"], "subtitle", 60)
        elif layout == "list":
            slide["heading"] = words(slide.get("heading"), "list heading", 40)
            slide["items"] = text_items(slide.get("items"), "list items", 2, 6)
        elif layout == "groups":
            slide["heading"] = words(slide.get("heading"), "group heading", 40)
            slide["groups"] = group_items(slide.get("groups"), "groups", 2, 3)
        elif layout in {"sequence", "steps"}:
            slide["heading"] = words(slide.get("heading"), "steps heading", 40)
            slide["steps"] = text_items(slide.get("steps"), "steps", 2, 4)
        elif layout == "parallel":
            slide["heading"] = words(slide.get("heading"), "parallel heading", 40)
            slide["lanes"] = group_items(slide.get("lanes"), "lanes", 2, 4)
        elif layout == "decision":
            slide["heading"] = words(slide.get("heading"), "decision heading", 40)
            slide["question"] = words(slide.get("question"), "question", 52)
            slide["options"] = text_items(slide.get("options"), "options", 1, 3)
            if any(len(option) > 16 for option in slide["options"]):
                fail("Decision options must be 16 characters or shorter.")
        elif layout == "numbers":
            slide["heading"] = words(slide.get("heading"), "numbers heading", 40)
            items = slide.get("items")
            if not isinstance(items, list) or not 2 <= len(items) <= 4:
                fail("A numbers picture needs 2 to 4 items.")
            slide["items"] = []
            for item in items:
                if not isinstance(item, dict):
                    fail("Every number item needs a value and a label.")
                slide["items"].append(
                    {
                        "value": words(item.get("value"), "number value", 8),
                        "label": words(item.get("label"), "number label", 14),
                    }
                )
        validated.append(slide)
    deck["slides"] = validated
    return deck


def esc(value: str) -> str:
    return xml.sax.saxutils.escape(value, {'"': "&quot;", "'": "&apos;"})


def svg_text(
    x: int,
    y: int,
    value: str,
    size: int = 30,
    color: str = INK,
    anchor: str = "middle",
    weight: int = 600,
    max_width: int = 1120,
) -> str:
    if not 35 <= x <= WIDTH - 35 or not 35 <= y <= HEIGHT - 25:
        fail("A picture contains text outside its safe area.")
    if len(value) * size * 0.62 > max_width:
        fail("Picture text is too wide; shorten it.")
    if anchor == "middle":
        available = 2 * min(x - 35, WIDTH - 35 - x)
    elif anchor == "start":
        available = WIDTH - 35 - x
    else:
        available = x - 35
    if len(value) * size * 0.62 > available:
        fail("Picture text is outside its safe area; shorten it.")
    return (
        f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-size="{size}" '
        f'font-weight="{weight}" fill="{color}">{esc(value)}</text>'
    )


def svg_box(
    x: int, y: int, width: int, height: int, color: str, radius: int = 16
) -> str:
    if x < 20 or y < 100 or x + width > WIDTH - 20 or y + height > 575:
        fail("A picture box is outside its safe area.")
    return (
        f'<rect x="{x}" y="{y}" width="{width}" height="{height}" '
        f'rx="{radius}" fill="{PAPER}" stroke="{color}" stroke-width="5"/>'
    )


def render_svg(deck: dict[str, Any], slide: dict[str, Any], number: int) -> str:
    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{OUTPUT_WIDTH}" '
        f'height="{OUTPUT_HEIGHT}" viewBox="0 0 {WIDTH} {HEIGHT}">',
        f'<rect width="{WIDTH}" height="{HEIGHT}" fill="{BACKGROUND}"/>',
        '<style>text{font-family:"Avenir Next",Arial,sans-serif}</style>',
        '<defs><marker id="arrow" markerWidth="12" markerHeight="12" '
        'refX="10" refY="6" orient="auto" markerUnits="userSpaceOnUse">'
        f'<path d="M0 0 L12 6 L0 12 Z" fill="{INK}"/></marker></defs>',
    ]
    label = "PLAN" if deck["kind"] == "plan" else "SUMMARY"
    out.append(svg_text(58, 57, label, 24, RED, "start", 700, 200))
    out.append(svg_text(WIDTH - 58, 57, f"{number:02}", 24, MUTED, "end", 600, 80))
    layout = slide["layout"]
    if layout == "title":
        out.append(svg_text(640, 250, slide["heading"], 44, INK, weight=700))
        if "subtitle" in slide:
            out.append(svg_text(640, 335, slide["subtitle"], 28, MUTED))
        out.append(f'<path d="M140 425 H1140" stroke="{TEAL}" stroke-width="14"/>')
        out.append(svg_text(640, 510, deck["title"], 32, INK, weight=650))
    else:
        out.append(svg_text(640, 145, slide["heading"], 42, INK, weight=700))
        if layout == "list":
            for index, item in enumerate(slide["items"]):
                y = 205 + index * 65
                out.append(f'<circle cx="170" cy="{y - 10}" r="14" fill="{RED}"/>')
                out.append(svg_text(210, y, item, 30, INK, "start", 550, 1020))
        elif layout == "groups":
            width = 350
            gap = 35
            start = (
                WIDTH
                - (len(slide["groups"]) * width + (len(slide["groups"]) - 1) * gap)
            ) // 2
            for index, group in enumerate(slide["groups"]):
                x = start + index * (width + gap)
                out.append(svg_box(x, 190, width, 360, [TEAL, PURPLE, GOLD][index]))
                out.append(
                    svg_text(
                        x + width // 2, 255, group["title"], 26, INK, max_width=300
                    )
                )
                text_y = 310
                for item in group["items"]:
                    for line in wrapped(item, 15, 3, "group item"):
                        out.append(
                            svg_text(
                                x + width // 2,
                                text_y,
                                line,
                                20,
                                MUTED,
                                max_width=300,
                            )
                        )
                        text_y += 24
                    text_y += 8
        elif layout in {"sequence", "steps"}:
            count = len(slide["steps"])
            width = 245
            gap = 38
            start = (WIDTH - (count * width + (count - 1) * gap)) // 2
            colors = [RED, TEAL, GOLD, PURPLE]
            for index, item in enumerate(slide["steps"]):
                x = start + index * (width + gap)
                out.append(svg_box(x, 210, width, 330, colors[index]))
                out.append(
                    svg_text(
                        x + width // 2,
                        280,
                        f"{index + 1}",
                        36,
                        colors[index],
                        weight=700,
                    )
                )
                for row, line in enumerate(wrapped(item, 16, 3, "step")):
                    out.append(
                        svg_text(
                            x + width // 2,
                            350 + row * 40,
                            line,
                            22,
                            INK,
                            max_width=220,
                        )
                    )
                if index + 1 < count:
                    out.append(
                        f'<path d="M{x + width + 7} 375 H{x + width + gap - 7}" '
                        f'stroke="{INK}" stroke-width="5" marker-end="url(#arrow)"/>'
                    )
        elif layout == "parallel":
            for index, lane in enumerate(slide["lanes"]):
                y = 200 + index * 90
                out.append(
                    svg_text(105, y + 8, lane["title"], 20, INK, "start", 650, 235)
                )
                out.append(
                    f'<path d="M330 {y} H1160" stroke="{TEAL}" stroke-width="5" '
                    'marker-end="url(#arrow)"/>'
                )
                for item_index, item in enumerate(lane["items"]):
                    x = 420 + item_index * 245
                    out.append(svg_box(x, y - 34, 205, 68, TEAL, 11))
                    for row, line in enumerate(wrapped(item, 12, 2, "lane item")):
                        out.append(
                            svg_text(
                                x + 102,
                                y - 4 + row * 25,
                                line,
                                22,
                                INK,
                                max_width=185,
                            )
                        )
        elif layout == "decision":
            out.append(svg_box(150, 190, 980, 130, RED))
            out.append(svg_text(640, 270, slide["question"], 28, INK, max_width=920))
            count = len(slide["options"])
            width = 310
            gap = 38
            start = (WIDTH - (count * width + (count - 1) * gap)) // 2
            for index, item in enumerate(slide["options"]):
                x = start + index * (width + gap)
                out.append(svg_box(x, 375, width, 145, [TEAL, GOLD, PURPLE][index]))
                out.append(svg_text(x + width // 2, 460, item, 26, INK, max_width=270))
        elif layout == "numbers":
            count = len(slide["items"])
            width = 250
            gap = 45
            start = (WIDTH - (count * width + (count - 1) * gap)) // 2
            for index, item in enumerate(slide["items"]):
                x = start + index * (width + gap)
                color = [RED, TEAL, GOLD, PURPLE][index]
                out.append(svg_box(x, 220, width, 270, color))
                out.append(
                    svg_text(
                        x + width // 2,
                        330,
                        item["value"],
                        42,
                        color,
                        weight=700,
                        max_width=210,
                    )
                )
                out.append(
                    svg_text(x + width // 2, 410, item["label"], 24, INK, max_width=210)
                )

    caption_lines = wrapped(slide["narration"], 65, 2, "narration")
    out.extend(
        [
            f'<rect x="0" y="585" width="{WIDTH}" height="135" fill="{INK}"/>',
            svg_text(
                640,
                638 if len(caption_lines) == 1 else 625,
                caption_lines[0],
                25,
                PAPER,
                weight=500,
            ),
        ]
    )
    if len(caption_lines) == 2:
        out.append(svg_text(640, 667, caption_lines[1], 25, PAPER, weight=500))
    out.append("</svg>")
    return "".join(out)


def locate_browser() -> str:
    configured = os.environ.get("OWNER_VIDEO_BROWSER")
    if configured:
        candidate = Path(configured).expanduser()
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
        fail("OWNER_VIDEO_BROWSER is not an executable browser path.")
    names = (
        "chromium",
        "chromium-browser",
        "google-chrome",
        "google-chrome-stable",
        "chrome",
        "microsoft-edge",
        "msedge",
    )
    for name in names:
        executable = shutil.which(name)
        if executable:
            return executable
    candidates = [
        Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"),
        Path("/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"),
        Path("/Applications/Chromium.app/Contents/MacOS/Chromium"),
        Path.home() / "Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        Path.home() / "Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
    ]
    for candidate in candidates:
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    fail(
        "No supported Chrome, Chromium, or Edge browser was found; install one to build a video."
    )


def run_checked(command: list[str], purpose: str) -> bytes:
    try:
        result = subprocess.run(command, check=False, capture_output=True, timeout=180)
    except (OSError, subprocess.TimeoutExpired) as exc:
        fail(f"{purpose} could not run: {exc}.")
    if result.returncode:
        detail = result.stderr.decode("utf-8", errors="replace").strip()
        fail(f"{purpose} failed: {detail or 'unknown tool error'}.")
    return result.stdout


def browser_command(browser: str, profile: Path, *arguments: str) -> list[str]:
    command = [
        browser,
        "--headless",
        "--disable-gpu",
        "--disable-background-networking",
        "--disable-extensions",
        "--hide-scrollbars",
        "--no-first-run",
        f"--user-data-dir={profile}",
        *arguments,
    ]
    if (
        sys.platform.startswith("linux")
        and hasattr(os, "geteuid")
        and os.geteuid() == 0
    ):
        command.insert(1, "--no-sandbox")
    return command


def render_picture(
    browser: str, svg: str, work: Path, index: int, ffmpeg: str
) -> tuple[Path, bytes]:
    svg_path = work / f"slide-{index:02}.svg"
    image_path = work / f"slide-{index:02}.png"
    svg = svg.replace(
        "</svg>",
        (
            "<script><![CDATA[document.fonts.ready.then(()=>{"
            "const safe=[...document.querySelectorAll('text')].every((item)=>{"
            "const box=item.getBBox();"
            f"return box.x>=0&&box.y>=0&&box.x+box.width<={WIDTH}"
            f"&&box.y+box.height<={HEIGHT};"
            "});document.documentElement.setAttribute('data-text-safe',String(safe));"
            "});]]></script></svg>"
        ),
    )
    svg_path.write_text(svg, encoding="utf-8")
    layout = run_checked(
        browser_command(
            browser,
            work / f"layout-profile-{index}",
            "--virtual-time-budget=1000",
            "--dump-dom",
            svg_path.as_uri(),
        ),
        f"Picture text check {index}",
    )
    if b'data-text-safe="true"' not in layout:
        fail(f"Picture {index} has text outside its frame or could not be checked.")
    command = browser_command(
        browser,
        work / f"image-profile-{index}",
        f"--window-size={OUTPUT_WIDTH},{OUTPUT_HEIGHT}",
        "--force-device-scale-factor=1",
        f"--screenshot={image_path}",
        svg_path.as_uri(),
    )
    run_checked(command, f"Browser picture {index}")
    if not image_path.is_file() or image_path.stat().st_size < 5000:
        fail(f"Picture {index} is empty; check the browser and input.")
    return image_path, picture_pixels(image_path, ffmpeg, index)


def picture_pixels(image_path: Path, ffmpeg: str, index: int) -> bytes:
    pixels = run_checked(
        [
            ffmpeg,
            "-v",
            "error",
            "-i",
            str(image_path),
            "-frames:v",
            "1",
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "pipe:1",
        ],
        f"Picture check {index}",
    )
    if len(pixels) != OUTPUT_WIDTH * OUTPUT_HEIGHT * 3 or len(set(pixels)) < 16:
        fail(f"Picture {index} is empty or has the wrong size.")
    return pixels


def model_files() -> tuple[Path, Path]:
    model_override = os.environ.get("OWNER_VIDEO_MODEL")
    voices_override = os.environ.get("OWNER_VIDEO_VOICES")
    if model_override or voices_override:
        model = Path(model_override or "").expanduser()
        voices = Path(voices_override or "").expanduser()
        if model.is_file() and voices.is_file():
            return model, voices
        fail("OWNER_VIDEO_MODEL and OWNER_VIDEO_VOICES must name existing local files.")
    cache_root = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))
    cache = cache_root / "owner-video"
    cache.mkdir(parents=True, exist_ok=True)
    outputs = (cache / "kokoro-v1.0.onnx", cache / "voices-v1.0.bin")
    for url, path in zip((MODEL_URL, VOICES_URL), outputs, strict=True):
        if path.is_file() and path.stat().st_size > 1_000_000:
            continue
        partial = path.with_suffix(path.suffix + ".part")
        try:
            with urllib.request.urlopen(url, timeout=30) as response:
                with partial.open("wb") as file:
                    shutil.copyfileobj(response, file)
            if partial.stat().st_size <= 1_000_000:
                fail(f"The downloaded {path.name} file is incomplete.")
            os.replace(partial, path)
        except (OSError, urllib.error.URLError, TimeoutError) as exc:
            partial.unlink(missing_ok=True)
            fail(f"Could not download {path.name} from its official release: {exc}.")
    return outputs


def pcm_from_file(ffmpeg: str, path: Path, purpose: str) -> bytes:
    return run_checked(
        [
            ffmpeg,
            "-v",
            "error",
            "-i",
            str(path),
            "-ar",
            str(SAMPLE_RATE),
            "-ac",
            "1",
            "-f",
            "s16le",
            "pipe:1",
        ],
        purpose,
    )


def kokoro_clips(
    slides: list[dict[str, Any]], ffmpeg: str, work: Path
) -> list[bytes] | None:
    try:
        module = importlib.import_module("kokoro_onnx")
        soundfile = importlib.import_module("soundfile")
    except ImportError:
        return None
    try:
        model, voices = model_files()
        engine = getattr(module, "Kokoro")(str(model), str(voices))
        clips: list[bytes] = []
        write_audio = getattr(soundfile, "write")
        for index, slide in enumerate(slides, start=1):
            audio, rate = engine.create(
                slide["narration"], voice="bf_emma", speed=1.0, lang="en-gb"
            )
            if len(audio) == 0 or int(rate) <= 0:
                fail(f"Kokoro returned no speech for slide {index}.")
            path = work / f"speech-{index:02}.wav"
            write_audio(path, audio, int(rate))
            clips.append(pcm_from_file(ffmpeg, path, f"Speech check {index}"))
        return clips
    except (
        BuildError,
        ImportError,
        OSError,
        RuntimeError,
        ValueError,
        subprocess.SubprocessError,
    ) as exc:
        print(
            f"Local Kokoro speech is unavailable; trying system speech ({exc}).",
            file=sys.stderr,
        )
        return None


def system_clips(
    slides: list[dict[str, Any]], ffmpeg: str, work: Path
) -> list[bytes] | None:
    say = shutil.which("say")
    if not say:
        return None
    clips: list[bytes] = []
    try:
        for index, slide in enumerate(slides, start=1):
            path = work / f"system-speech-{index:02}.aiff"
            result = subprocess.run(
                [say, "-o", str(path), slide["narration"]],
                check=False,
                capture_output=True,
                timeout=60,
            )
            if result.returncode:
                detail = result.stderr.decode("utf-8", errors="replace").strip()
                fail(f"System speech failed: {detail or 'unknown speech error'}.")
            clips.append(pcm_from_file(ffmpeg, path, f"Speech check {index}"))
        return clips
    except (BuildError, OSError, subprocess.SubprocessError) as exc:
        print(
            f"System speech is unavailable; using captions only ({exc}).",
            file=sys.stderr,
        )
        return None


def timestamp(seconds: float) -> str:
    milliseconds = round(seconds * 1000)
    hours, remainder = divmod(milliseconds, 3_600_000)
    minutes, remainder = divmod(remainder, 60_000)
    whole_seconds, milliseconds = divmod(remainder, 1000)
    return f"{hours:02}:{minutes:02}:{whole_seconds:02},{milliseconds:03}"


def make_captions(slides: list[dict[str, Any]], frames: list[int]) -> str:
    entries: list[str] = []
    elapsed = 0
    for index, (slide, frame_count) in enumerate(
        zip(slides, frames, strict=True), start=1
    ):
        start = elapsed / FPS
        elapsed += frame_count
        end = elapsed / FPS
        caption = "\n".join(wrapped(slide["narration"], 65, 2, "caption"))
        entries.append(f"{index}\n{timestamp(start)} --> {timestamp(end)}\n{caption}")
    return "\n\n".join(entries) + "\n"


def check_captions(captions: str, slides: list[dict[str, Any]]) -> None:
    entries = [item.splitlines()[2:] for item in captions.strip().split("\n\n")]
    actual = [" ".join(line.strip() for line in entry) for entry in entries]
    expected = [slide["narration"] for slide in slides]
    if actual != expected:
        fail("Caption text does not match the narration.")


def verify_video(
    ffmpeg: str,
    ffprobe: str,
    path: Path,
    frames: int,
    clips: list[bytes] | None,
    frame_counts: list[int],
) -> float:
    probe = run_checked(
        [
            ffprobe,
            "-v",
            "error",
            "-count_frames",
            "-show_entries",
            "format=duration:stream=codec_type,nb_read_frames",
            "-of",
            "json",
            str(path),
        ],
        "Finished video check",
    )
    try:
        info = json.loads(probe)
        streams = info["streams"]
        video = next(stream for stream in streams if stream["codec_type"] == "video")
        duration = float(info["format"]["duration"])
        frame_total = int(video["nb_read_frames"])
    except (
        KeyError,
        StopIteration,
        TypeError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        fail(f"Could not read the finished video details: {exc}.")
    if frame_total != frames:
        fail(f"Finished video has {frame_total} frames; expected {frames}.")
    if not 0 < duration < MAX_SECONDS:
        fail("Finished video must be shorter than two minutes.")
    if clips is not None:
        audio_streams = [
            stream for stream in streams if stream["codec_type"] == "audio"
        ]
        if not audio_streams:
            fail("Finished video has no audio stream.")
        decoded = run_checked(
            [
                ffmpeg,
                "-v",
                "error",
                "-i",
                str(path),
                "-map",
                "0:a:0",
                "-f",
                "s16le",
                "-acodec",
                "pcm_s16le",
                "-ac",
                "1",
                "-ar",
                str(SAMPLE_RATE),
                "pipe:1",
            ],
            "Finished audio check",
        )
        samples = array.array("h")
        samples.frombytes(decoded)
        if sys.byteorder != "little":
            samples.byteswap()
        elapsed_frames = 0
        for index, (clip, count) in enumerate(
            zip(clips, frame_counts, strict=True), start=1
        ):
            start = elapsed_frames * SAMPLE_RATE // FPS
            length = min(len(clip) // 2, count * SAMPLE_RATE // FPS)
            segment = samples[start : start + length]
            if len(segment) < length - SAMPLE_RATE // 10:
                fail(f"Finished video cuts off spoken part {index}.")
            active = sum(abs(sample) > 60 for sample in segment)
            if active < max(12, int(SAMPLE_RATE * 0.015)):
                fail(f"Finished video has no sound in spoken part {index}.")
            elapsed_frames += count
    return duration


def copy_to_destination(source: Path, destination: Path) -> None:
    handle, temporary = tempfile.mkstemp(
        prefix=f".{destination.stem}.",
        suffix=destination.suffix,
        dir=destination.parent,
    )
    os.close(handle)
    temp_path = Path(temporary)
    try:
        shutil.copyfile(source, temp_path)
        os.replace(temp_path, destination)
    finally:
        temp_path.unlink(missing_ok=True)


def build_video(
    deck: dict[str, Any],
    output: Path,
    browser: str,
    ffmpeg: str,
    ffprobe: str,
    captions_only: bool,
    offline: bool = False,
    motion: dict[int, list[Path]] | None = None,
    require_speech: bool = False,
) -> tuple[float, int, bool]:
    output = output.expanduser().resolve()
    captions_path = output.with_suffix(".srt")
    if output.exists() or captions_path.exists():
        fail(f"Output already exists: {output.name} or {captions_path.name}.")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="owner-video-") as temp_name:
        work = Path(temp_name)
        images: list[list[bytes]] = []
        for index, slide in enumerate(deck["slides"], start=1):
            if motion and index in motion:
                images.append(
                    [picture_pixels(path, ffmpeg, index) for path in motion[index]]
                )
                continue
            svg = render_svg(deck, slide, index)
            _, pixels = render_picture(browser, svg, work, index, ffmpeg)
            images.append([pixels])
        if len(images) != len(deck["slides"]):
            fail("The number of finished pictures does not match the slides.")

        clips: list[bytes] | None = None
        if not captions_only and not offline:
            clips = kokoro_clips(deck["slides"], ffmpeg, work)
            if clips is None:
                clips = system_clips(deck["slides"], ffmpeg, work)
            if clips is None:
                if require_speech:
                    fail("Install Kokoro or enable macOS speech for a narrated recap.")
                print(
                    "No local speech engine is available; building captions only.",
                    file=sys.stderr,
                )
        frame_counts = [
            max(1, math.ceil((len(clip) / (2 * SAMPLE_RATE) + 0.45) * FPS))
            if clips is not None
            else 4 * FPS
            for clip in clips or [b""] * len(images)
        ]
        for index, pictures in enumerate(images):
            if len(pictures) > 1:
                frame_counts[index] = max(frame_counts[index], len(pictures) * FPS)
        total_frames = sum(frame_counts)
        if total_frames >= MAX_SECONDS * FPS:
            fail(
                "The finished video would be two minutes or longer; shorten the narration."
            )

        raw_audio: Path | None = None
        if clips is not None:
            raw_audio = work / "mix.pcm"
            with raw_audio.open("wb") as mix:
                for clip, count in zip(clips, frame_counts, strict=True):
                    target_samples = count * SAMPLE_RATE // FPS
                    silence_samples = max(0, target_samples - len(clip) // 2)
                    mix.write(clip)
                    mix.write(b"\x00\x00" * silence_samples)

        video_temp = work / "finished.mp4"
        command = [
            ffmpeg,
            "-y",
            "-v",
            "error",
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "-s",
            f"{OUTPUT_WIDTH}x{OUTPUT_HEIGHT}",
            "-r",
            str(FPS),
            "-i",
            "pipe:0",
        ]
        if raw_audio:
            command.extend(
                [
                    "-f",
                    "s16le",
                    "-ar",
                    str(SAMPLE_RATE),
                    "-ac",
                    "1",
                    "-i",
                    str(raw_audio),
                ]
            )
        command.extend(["-c:v", "libx264", "-preset", "medium", "-crf", "20"])
        if raw_audio:
            command.extend(["-c:a", "aac", "-b:a", "128k", "-shortest"])
        else:
            command.append("-an")
        command.extend(
            ["-pix_fmt", "yuv420p", "-movflags", "+faststart", str(video_temp)]
        )
        try:
            process = subprocess.Popen(
                command, stdin=subprocess.PIPE, stderr=subprocess.PIPE
            )
        except OSError as exc:
            fail(f"ffmpeg could not start: {exc}.")
        assert process.stdin is not None
        try:
            for pictures, count in zip(images, frame_counts, strict=True):
                for frame in range(count):
                    process.stdin.write(pictures[frame * len(pictures) // count])
            process.stdin.close()
            error = process.stderr.read() if process.stderr else b""
            status = process.wait(timeout=180)
        except (BrokenPipeError, OSError, subprocess.TimeoutExpired) as exc:
            process.kill()
            process.wait()
            fail(f"ffmpeg could not finish the video: {exc}.")
        if status:
            fail(f"ffmpeg failed: {error.decode('utf-8', errors='replace').strip()}.")

        caption_text = make_captions(deck["slides"], frame_counts)
        check_captions(caption_text, deck["slides"])
        caption_temp = work / "finished.srt"
        caption_temp.write_text(caption_text, encoding="utf-8")
        duration = verify_video(
            ffmpeg, ffprobe, video_temp, total_frames, clips, frame_counts
        )
        copy_to_destination(video_temp, output)
        try:
            copy_to_destination(caption_temp, captions_path)
        except OSError:
            output.unlink(missing_ok=True)
            raise
    return duration, len(images), clips is not None


def tools() -> tuple[str, str, str]:
    ffmpeg = shutil.which("ffmpeg")
    ffprobe = shutil.which("ffprobe")
    if not ffmpeg or not ffprobe:
        fail("Install ffmpeg and ffprobe before building a video.")
    return locate_browser(), ffmpeg, ffprobe


def self_test(browser: str, ffmpeg: str, ffprobe: str) -> None:
    test_deck = validate_deck(
        {
            "kind": "summary",
            "title": "Offline video check",
            "slides": [
                {
                    "layout": "title",
                    "heading": "Offline test",
                    "subtitle": "No network or speech",
                    "narration": "This test makes one local picture.",
                },
                {
                    "layout": "steps",
                    "heading": "Two pictures",
                    "steps": ["Render the first picture", "Render the second picture"],
                    "narration": "Both pictures and captions stay local.",
                },
            ],
        }
    )
    with tempfile.TemporaryDirectory(prefix="owner-video-test-") as temp_name:
        output = Path(temp_name) / "self-test.mp4"
        duration, pictures, spoke = build_video(
            test_deck, output, browser, ffmpeg, ffprobe, True, offline=True
        )
        if pictures != 2 or not output.is_file() or duration >= MAX_SECONDS or spoke:
            fail("Offline self-test did not produce two short, silent pictures.")
    print(f"SELF-TEST PASS: {pictures} pictures, {duration:.1f} seconds, no network.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", nargs="?", type=Path, help="Local JSON deck")
    parser.add_argument(
        "--output", type=Path, help="Output MP4 (defaults to Downloads)"
    )
    parser.add_argument(
        "--captions-only", action="store_true", help="Do not make speech"
    )
    parser.add_argument(
        "--self-test", action="store_true", help="Build two offline test pictures"
    )
    args = parser.parse_args()
    try:
        browser, ffmpeg, ffprobe = tools()
        if args.self_test:
            if args.input or args.output:
                fail("--self-test does not take an input or output path.")
            self_test(browser, ffmpeg, ffprobe)
            return 0
        if not args.input:
            fail("Provide a JSON input file, or use --self-test.")
        try:
            raw = json.loads(args.input.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
            fail(f"Could not read the local JSON input: {exc}.")
        deck = validate_deck(raw)
        output = args.output or (Path.home() / "Downloads" / f"{args.input.stem}.mp4")
        duration, pictures, spoke = build_video(
            deck, output, browser, ffmpeg, ffprobe, args.captions_only
        )
        mode = "speech" if spoke else "captions only"
        print(
            f"Created {output.expanduser()} ({duration:.1f}s, {pictures} pictures, {mode})."
        )
        print(f"Captions: {output.with_suffix('.srt').expanduser()}")
        return 0
    except BuildError as exc:
        print(f"owner-video: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
