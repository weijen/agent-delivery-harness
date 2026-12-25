#!/usr/bin/env bash
# Regression sensor for issue #662: owner-video stays opt-in and builds offline.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
INSTALL="${ROOT}/scripts/install-harness.sh"
BUILDER="${ROOT}/.github/skills/owner-video/build_video.py"
PYTHON="${PYTHON:-python3}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'owner-video test: %s\n' "$*" >&2
  exit 1
}

"$INSTALL" "${TMP_DIR}/default" --write >"${TMP_DIR}/default-install.log" 2>&1 \
  || fail "default installation failed."
[ ! -e "${TMP_DIR}/default/.github/skills/owner-video/SKILL.md" ] \
  || fail "default installation included the optional owner-video skill."

"$INSTALL" "${TMP_DIR}/selected" --write --with-owner-video \
  >"${TMP_DIR}/selected-install.log" 2>&1 \
  || fail "selected installation failed."
[ -f "${TMP_DIR}/selected/.github/skills/owner-video/SKILL.md" ] \
  || fail "selected installation did not include the owner-video skill."
[ -f "${TMP_DIR}/selected/.github/skills/owner-video/build_video.py" ] \
  || fail "selected installation did not include the video builder."

mkdir -p "${TMP_DIR}/fake-bin"
cat >"${TMP_DIR}/fake-tools.py" <<'PY'
import json
import re
import struct
import sys
from pathlib import Path


def fail(message):
    print(message, file=sys.stderr)
    raise SystemExit(2)


def fake_browser(args):
    if "--dump-dom" in args:
        print('<html data-text-safe="true"></html>')
        return
    screenshot = next(
        (arg.split("=", 1)[1] for arg in args if arg.startswith("--screenshot=")),
        None,
    )
    window = next(
        (arg.split("=", 1)[1] for arg in args if arg.startswith("--window-size=")),
        None,
    )
    if not screenshot or not window:
        fail("unexpected browser invocation")
    width, height = (int(value) for value in window.split(","))
    image = f"fake image width={width} height={height}\n".encode() + b"x" * 6000
    Path(screenshot).write_bytes(image)


def fake_video(path):
    with path.open("rb") as video:
        return json.loads(video.readline()), video.read()


def fake_ffmpeg(args):
    if args[-1] == "pipe:1":
        input_path = Path(args[args.index("-i") + 1])
        if input_path.suffix == ".png":
            image = input_path.read_bytes()
            match = re.search(rb"width=(\d+) height=(\d+)", image)
            if not match:
                fail("fake screenshot dimensions were missing")
            width, height = (int(value) for value in match.groups())
            size = width * height * 3
            pattern = bytes(range(256))
            sys.stdout.buffer.write((pattern * ((size + 255) // 256))[:size])
        elif input_path.suffix == ".aiff":
            sys.stdout.buffer.write(struct.pack("<h", 1000) * 4800)
        elif input_path.suffix == ".mp4":
            metadata, pcm = fake_video(input_path)
            if not metadata["audio"] or not pcm:
                fail("finished video did not contain fake audio")
            sys.stdout.buffer.write(pcm)
        else:
            fail(f"unexpected ffmpeg input: {input_path.suffix}")
        return

    output = Path(args[-1])
    size_index = args.index("-s") + 1
    width, height = (int(value) for value in args[size_index].split("x"))
    frame_bytes = width * height * 3
    raw_video = sys.stdin.buffer.read()
    if not raw_video or len(raw_video) % frame_bytes:
        fail("raw video input had an invalid size")
    rate = float(args[args.index("-r") + 1])
    input_indexes = [index for index, value in enumerate(args) if value == "-i"]
    pcm = b""
    if len(input_indexes) > 1:
        audio_path = Path(args[input_indexes[1] + 1])
        pcm = audio_path.read_bytes()
        if not pcm or not any(pcm):
            fail("fake speech mix was empty or silent")
    metadata = {
        "frames": len(raw_video) // frame_bytes,
        "rate": rate,
        "audio": bool(pcm),
    }
    output.write_bytes(json.dumps(metadata).encode("utf-8") + b"\n" + pcm)


def fake_ffprobe(args):
    video = Path(args[-1])
    metadata, _ = fake_video(video)
    streams = [
        {"codec_type": "video", "nb_read_frames": str(metadata["frames"])}
    ]
    if metadata["audio"]:
        streams.append({"codec_type": "audio"})
    json.dump(
        {
            "format": {"duration": str(metadata["frames"] / metadata["rate"])},
            "streams": streams,
        },
        sys.stdout,
    )


def fake_say(args):
    if len(args) < 3 or args[0] != "-o":
        fail("unexpected say invocation")
    Path(args[1]).write_bytes(b"generated fake speech input")


tool, *args = sys.argv[1:]
{
    "browser": fake_browser,
    "ffmpeg": fake_ffmpeg,
    "ffprobe": fake_ffprobe,
    "say": fake_say,
}[tool](args)
PY
for tool in browser ffmpeg ffprobe say; do
  cat >"${TMP_DIR}/fake-bin/${tool}" <<'TOOL'
#!/usr/bin/env bash
set -euo pipefail
exec "$OWNER_VIDEO_TEST_PYTHON" "$OWNER_VIDEO_TEST_HELPER" "${0##*/}" "$@"
TOOL
  chmod +x "${TMP_DIR}/fake-bin/${tool}"
done

if ! SELF_TEST_OUTPUT="$(
  PATH="${TMP_DIR}/fake-bin:${PATH}" \
    OWNER_VIDEO_BROWSER="${TMP_DIR}/fake-bin/browser" \
    OWNER_VIDEO_TEST_HELPER="${TMP_DIR}/fake-tools.py" \
    OWNER_VIDEO_TEST_PYTHON="$PYTHON" \
    "$PYTHON" "$BUILDER" --self-test 2>&1
)"; then
  printf '%s\n' "$SELF_TEST_OUTPUT" >&2
  fail "offline, silent builder check failed."
fi
case "$SELF_TEST_OUTPUT" in
  *"SELF-TEST PASS: 2 pictures,"*"no network."*) ;;
  *) fail "offline check did not confirm two pictures and no network: ${SELF_TEST_OUTPUT}" ;;
esac

cat >"${TMP_DIR}/deck.json" <<'JSON'
{
  "kind": "summary",
  "title": "Local audio check",
  "slides": [
    {
      "layout": "title",
      "heading": "Fake audio",
      "narration": "Fake audio stays local."
    }
  ]
}
JSON

if ! PATH="${TMP_DIR}/fake-bin:${PATH}" \
  OWNER_VIDEO_BROWSER="${TMP_DIR}/fake-bin/browser" \
  OWNER_VIDEO_TEST_HELPER="${TMP_DIR}/fake-tools.py" \
  OWNER_VIDEO_TEST_PYTHON="$PYTHON" \
  OWNER_VIDEO_MODEL="${TMP_DIR}/missing-model.onnx" \
  OWNER_VIDEO_VOICES="${TMP_DIR}/missing-voices.bin" \
  "$PYTHON" "$BUILDER" "${TMP_DIR}/deck.json" \
  --output "${TMP_DIR}/fake-voice.mp4" >"${TMP_DIR}/fake-build.log" 2>&1; then
  cat "${TMP_DIR}/fake-build.log" >&2
  fail "offline fake-audio build failed."
fi
[ -s "${TMP_DIR}/fake-voice.mp4" ] || fail "fake-audio video was not created."
[ -s "${TMP_DIR}/fake-voice.srt" ] || fail "fake-audio captions were not created."
grep -Fq "Fake audio stays local." "${TMP_DIR}/fake-voice.srt" \
  || fail "fake-audio captions did not match the narration."
if ! PROBE_OUTPUT="$(
  OWNER_VIDEO_TEST_HELPER="${TMP_DIR}/fake-tools.py" \
    OWNER_VIDEO_TEST_PYTHON="$PYTHON" \
    "${TMP_DIR}/fake-bin/ffprobe" "${TMP_DIR}/fake-voice.mp4" 2>&1
)"; then
  printf '%s\n' "$PROBE_OUTPUT" >&2
  fail "fake-audio artifact could not be inspected after builder teardown."
fi
if ! printf '%s\n' "$PROBE_OUTPUT" | "$PYTHON" -c '
import json
import sys

probe = json.load(sys.stdin)
duration = float(probe["format"]["duration"])
has_audio = any(stream.get("codec_type") == "audio" for stream in probe["streams"])
if not 0 < duration < 15 or not has_audio:
    raise SystemExit(1)
'; then
  fail "fake-audio artifact did not retain short duration and audio after teardown."
fi
grep -Fq "pictures, speech)." "${TMP_DIR}/fake-build.log" \
  || fail "fake-audio build did not report speech output."

printf '%s\n' 'Owner-video install and offline build checks passed.'
