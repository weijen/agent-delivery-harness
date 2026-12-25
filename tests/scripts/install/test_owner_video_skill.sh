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

FFMPEG="$(command -v ffmpeg || true)"
[ -n "$FFMPEG" ] || fail "ffmpeg is required for the local video check."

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

if ! SELF_TEST_OUTPUT="$("$PYTHON" "$BUILDER" --self-test 2>&1)"; then
  printf '%s\n' "$SELF_TEST_OUTPUT" >&2
  fail "offline, silent builder check failed."
fi
case "$SELF_TEST_OUTPUT" in
  *"SELF-TEST PASS: 2 pictures,"*"no network."*) ;;
  *) fail "offline check did not confirm two pictures and no network: ${SELF_TEST_OUTPUT}" ;;
esac

mkdir -p "${TMP_DIR}/fake-bin"
cat >"${TMP_DIR}/fake-bin/say" <<'SAY'
#!/usr/bin/env bash
set -euo pipefail
[ "$#" -ge 3 ] && [ "$1" = "-o" ] || exit 2
OUTPUT="$2"
shift 2
[ "$#" -gt 0 ] || exit 2
"${OWNER_VIDEO_TEST_FFMPEG}" -y -v error \
  -f lavfi -i "sine=frequency=440:sample_rate=24000:duration=4" \
  -c:a pcm_s16be -f aiff "${OUTPUT}"
SAY
chmod +x "${TMP_DIR}/fake-bin/say"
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
  OWNER_VIDEO_TEST_FFMPEG="$FFMPEG" \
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

DURATION="$(ffprobe -v error -show_entries format=duration \
  -of default=noprint_wrappers=1:nokey=1 "${TMP_DIR}/fake-voice.mp4")"
awk -v duration="$DURATION" 'BEGIN { exit !(duration > 0 && duration < 15) }' \
  || fail "fake-audio video was not short: ${DURATION} seconds."
AUDIO_TYPE="$(ffprobe -v error -select_streams a:0 \
  -show_entries stream=codec_type -of default=noprint_wrappers=1:nokey=1 \
  "${TMP_DIR}/fake-voice.mp4")"
[ "$AUDIO_TYPE" = "audio" ] || fail "fake-audio video did not contain audio."

printf '%s\n' 'Owner-video install and offline build checks passed.'
