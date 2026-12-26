---
name: owner-video
description: 'Create a short, private video from a requested day of work, an approved written plan or a completed parent or batch summary, only when this skill was selected during installation or the owner asks for a video.'
---

# Explain to the owner with a video

For a requested day recap, follow [Recap a day](#recap-a-day) instead of the
plan and completion rules below. Never publish a day recap or its sources.

Use this skill only when the project selected it during harness installation
with `--with-owner-video`, or when the owner asks for a video. Make a plan video
only when an owner-approved plan has at least three child issues or more than
one level. Make a summary video only after a parent issue or batch is complete.
Do not make videos for small plans or every issue.

The written plan or summary is the source of truth. Post it first. Use only its
facts, numbers, decisions, open problems and owner actions in the video. Say
clearly what is not done. Mark examples as examples. Use one idea on each
picture, plain English, and no more than about 15 words per sentence.

Start with why the owner should care. Use words for people outside the project.
Name work by what it does, not by an issue letter, file or tool. Explain any
technical word in the same sentence. Speak to the owner as "you".

Carry one marked example through the video. Keep details that do not change a
decision in the written plan or summary. Connect the narration as one story:
the problem, the change for the owner, evidence it worked, then what happens
next. Name who owns each next step; do not imply an owner action unless the
source contains a real action. Use a before-and-after picture when it explains
a measurable change better than a list.

Keep the same marked example active across the video; do not isolate it to one
picture. Never imply that speed justifies lost coverage; report only changes
approved in the written plan.

For a summary, say what changed, what owner-relevant work is not done, and any
real action the owner must take. Leave out setup attempts and tool or model
details unless they changed the result. Label test-only questions as examples;
do not turn them into owner requests. Ask for approval only when it is still
open. State completed results and recorded decision details, not only trial
counts. If no real action remains, say, "You do not need to do anything." Keep
the video under two minutes.

Use the ready-made layouts. Fill the picture area, use text at least 30 pixels
high in a 1080-pixel frame, and show dependencies with arrows.

Before sharing, give only the spoken text to another agent. Do not give it the
issue or plan. Ask it why the change matters and whether the owner must do
anything. If it cannot explain the result or invents an owner action, rewrite
the text and repeat the check. Record the agent's understanding on the issue
for each video.

Only the agent that talks to the owner makes a video. An unattended worker does
not. A video never delays the work. If a local tool is missing or the build
fails, say so in one line and continue from the written plan or summary.

## Build

Create a UTF-8 JSON file with a `kind` (`plan` or `summary`), a `title`, and a
`slides` array. Each slide has a `layout`, a `narration` sentence, and the fields
for that picture:

| Layout | Fields |
| --- | --- |
| `title` | `heading`, optional `subtitle` |
| `list` | `heading`, `items` |
| `groups` | `heading`, `groups` with a `title` and `items` each |
| `sequence` | `heading`, `steps` |
| `parallel` | `heading`, `lanes` with a `title` and `items` each |
| `steps` | `heading`, `steps` |
| `decision` | `heading`, `question`, `options` |
| `numbers` | `heading`, `items` with a `value` and `label` each |

Choose a ready-made layout for each picture. Do not write new HTML or change
the design. Keep the narration short. It is also the exact caption text.

Run the builder from the project root. Put the output in Downloads or a
Git-ignored directory. The builder does not upload the input or output.

```sh
uv run --no-project --python 3.12 \
  --with kokoro-onnx --with soundfile --with numpy \
  python .github/skills/owner-video/build_video.py plan.json \
  --output "$HOME/Downloads/plan-video.mp4"
```

Kokoro speech runs on the computer. The first speech build downloads the model
and voice assets once into the user's cache. The builder uses macOS `say` if
Kokoro is not available. If neither local speech option works, it creates a
captions-only video. Install a supported browser and `ffmpeg` with `ffprobe`;
if either is missing, the builder gives an error and does not create a video.
On Linux, captions-only mode works without speech.

Before sharing the result with the owner, check the video and its `.srt`
captions. Confirm that every narration sentence is present and easy to read.
Keep both files on the owner's computer. Do not commit, upload, or attach them
to an issue unless the owner asks.

Run the offline check with:

```sh
python .github/skills/owner-video/build_video.py --self-test
```

It uses no speech model and makes no network request.

## Recap a day

Ask once, for example: “Make a private video of demo/one and demo/two from
02:00 to 08:00 UTC on 1 January 2025. Leave out private titles.”
Add “let me edit first” to pause after the preview.

The owner-facing agent runs these steps from the installed project root.
Use an authenticated `gh`, Python 3.12, Chrome, Chromium or Edge, `ffmpeg`
and `ffprobe`. A recap needs local speech: macOS `say` or the Kokoro
environment in [Build](#build). For Kokoro, use that `uv run` prefix for
the render command. Do not upload the history, story or results.

1. Activate the project identity. Collect the requested repositories and
   exact bounds once in a new private folder. Omit titles by default.
   Supply only approved replacements with `--name`. Add `--human` and
   `--coordinator` only for known counts, including zero.

   ```sh
   source scripts/lib/github-identity-lib.sh && harness_identity_activate "$PWD"
   skill=.github/skills/owner-video
   mkdir -p .copilot-tracking/tmp
   day=$(mktemp -d .copilot-tracking/tmp/day.XXXXXX)
   python "$skill/day_history.py" --repo demo/one --repo demo/two \
     --start 2025-01-01T02:00:00Z --end 2025-01-01T08:00:00Z > "$day/history.json"
   ```

2. Read the events in the interval. Write `story.txt` in that folder in
   plain English: one short opening line about what changed for the owner,
   then one line explaining a change visible on the map. For example, if
   supported: “Work moved into review.” Then “The team reopened the build
   task.” Do not invent causes or include names, paths, markup or counts
   (even in words). If nothing happened, say so. Preview the exact script:

   ```sh
   python "$skill/day_recap.py" "$day/history.json" "$day/story.txt"
   ```

3. Check the prose against the events and remove private details. If the
   owner wants edits, wait for them and preview again. The last two lines
   come from the final snapshot. Missing help counts read “not recorded”.
   Render from the same files:

   ```sh
   python "$skill/day_recap.py" "$day/history.json" "$day/story.txt" \
     --output "$day/recap.mp4"
   ```

Play the MP4 with its matching `.srt` subtitles and compare the `.txt`
transcript. Check the clock and cumulative counts. The map samples up to
16 moments, including both ends, not equal intervals. The builder keeps
the video under two minutes. Give the owner the local files outside any
temporary worktree before cleanup. Never attach them to an issue.

## Make local frames from a day of work

Use the same `day_history.py` JSON file for the pictures and the summary.
Keep it private: it contains repository names. The map uses P1, P2 and so on
in `--repo` order. Titles are blank unless you supplied a safe replacement
with `--name 'demo/one#1=Build'` during collection. Do not include paths.

From the project root, choose a new output folder and one `--at` per picture.
Use whole seconds with a time zone inside the collected interval.

```sh
python .github/skills/owner-video/day_frames.py .copilot-tracking/tmp/day.json \
  --at 2025-01-01T02:00:00Z --at 2025-01-01T06:00:00Z \
  --output .copilot-tracking/tmp/frames
```

The local browser writes `0000.png`, `0001.png`, and so on in request order
at 1920 by 1080 pixels. Add `--html` to inspect pages instead of pictures.
Check readability before assembly, especially for large maps. Keep both formats local.

For a time-lapse, call `day_frames.render(history, times, output)` with the
loaded JSON, a list of UTC timestamps and a new `Path`. Use `day_history.snapshot`
at the same times for the numbers. New and finished are cumulative, not card
counts. The map shows unfinished work, issues changed since the start and
their linked parents and blockers. Missing status reads `not recorded`.

## Voice source and licence

The builder downloads the Kokoro ONNX model and voice pack from the
[kokoro-onnx model release](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.1).
The upstream project identifies its inference package as MIT licensed and the
Kokoro model as Apache-2.0. The model's
[official card](https://huggingface.co/hexgrad/Kokoro-82M) identifies its
weights as Apache-2.0; its
[voice list](https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md)
describes `bf_emma`, the British English voice used by this skill. Read the
upstream licence and notices before redistributing model files. The skill does
not include model or voice files.
