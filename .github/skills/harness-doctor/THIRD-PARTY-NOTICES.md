# Third-party notices

This skill includes three unmodified files from Anthropic's
[claude-api skill](https://github.com/anthropics/skills/blob/719bc4d770751e89b8937629f83a2f87bcdef070/skills/claude-api/SKILL.md).

Copyright 2026 Anthropic, PBC.

The two guides stay under the [Apache License 2.0](LICENSE-Anthropic.txt). The
rest of this project, including [SKILL.md](SKILL.md), uses the MIT License. If you
redistribute the guides, include the licence and this notice.

Anthropic does not endorse or maintain this skill.

## Source

- Commit: `719bc4d770751e89b8937629f83a2f87bcdef070`
- Retrieved: 2026-12-23 (UTC)

| Local file | Source at that commit | Git blob ID |
| --- | --- | --- |
| [prompt-audit.md](references/prompt-audit.md) | [prompt-audit.md](https://github.com/anthropics/skills/blob/719bc4d770751e89b8937629f83a2f87bcdef070/skills/claude-api/shared/prompt-audit.md) | `04c237c038f21749e167b46fa3efeb1f51a9d27a` |
| [harness-audit.md](references/harness-audit.md) | [harness-audit.md](https://github.com/anthropics/skills/blob/719bc4d770751e89b8937629f83a2f87bcdef070/skills/claude-api/shared/harness-audit.md) | `def85d66665612a39dfea393ac4d36bc164df283` |
| [LICENSE-Anthropic.txt](LICENSE-Anthropic.txt) | [LICENSE.txt](https://github.com/anthropics/skills/blob/719bc4d770751e89b8937629f83a2f87bcdef070/skills/claude-api/LICENSE.txt) | `4f881c52d1f72f4cfb720e339e2d35c3058d01a9` |

## Update the copies

Agents follow this text, so a person must review each update. Do not automate it.

1. Find the latest commit that changed each file in
   [the upstream folder](https://github.com/anthropics/skills/commits/main/skills/claude-api/shared).
   Choose one commit for all three files.
2. Download the files at that commit. Compare them with the local copies and
   read every change. Look for new commands, network access, file writes or
   anything that weakens approval, review or security controls.
3. Check that the licence is still Apache 2.0, and whether upstream has added a
   `NOTICE` file. If the terms changed, stop and ask the owner.
4. Replace the local files. Do not edit them. Put local rules in
   [SKILL.md](SKILL.md), and check that its list of files that are not included
   is still correct.
5. Update the commit, date, links and blob IDs above. Get each ID with
   `git hash-object --no-filters <file>`.
6. Run `bash tests/meta/test_harness_doctor_vendored_files.sh`.
