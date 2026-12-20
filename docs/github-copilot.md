# GitHub Copilot

## Instruction discovery

The shared entry point is
[.github/copilot-instructions.md](../.github/copilot-instructions.md), a standard
repository instruction source for Copilot CLI and VS Code. It routes issue
delivery to the canonical lifecycle under `.github/instructions/`; the detailed
lifecycle and workflow guide are deliberately not blanket `applyTo: '**'` rules.
Questions and read-only reviews do not enter the delivery pipeline.

Harness customizations use Copilot's native repository locations:

| Asset | Location |
| --- | --- |
| Repository instructions | `.github/copilot-instructions.md` |
| Path-specific instructions | `.github/instructions/*.instructions.md` |
| Custom agents | `.github/agents/*.agent.md` |
| Skills | `.github/skills/<name>/SKILL.md` |
| Task prompts | `.github/prompts/*.prompt.md` |

No editor-specific location settings or duplicate customization copies are
required. Personal `~/.copilot/` configuration and runtime records are separate
from these project assets. CLI also reads root `AGENTS.md`; adopters retain
their own map rather than receiving this source repository's map.
Use `copilot instruction list --json` from the checkout to inspect what that CLI
process discovers (host-projected instructions are excluded). Follow the entry
point's links to load the relevant details; they are not all automatically loaded.
In VS Code, use **Chat: Open Customizations** to inspect discovered instructions,
agents, skills, and prompts. Discovery does not prove that a model followed them.

For reader-focused documents, request the
[`document-writing` skill](../.github/skills/document-writing/SKILL.md). It
guides document type, format, diagrams and ASD-STE100 verification; use it
alongside any applicable format-specific skill.

Both installer profiles ship the entry point, lifecycle, workflow guide and
session prompt. Normal installer reconciliation preserves differing adopter
instructions and reports conflicts; resolve those by incorporating the routing
links into the project's existing instructions rather than overwriting them.

## Running the task prompts

The [central workflow guide](HARNESS.md#lifecycle) explains stage ownership,
commands and evidence; its [recovery flow](HARNESS.md#review-and-recovery) covers
requested changes and blocked validation/CI/merge. This page owns host discovery,
invocation and runtime records, not another lifecycle.

| Host | Invocation |
| --- | --- |
| VS Code | Invoke `/session-ritual` from the native prompt directory, or open `.github/prompts/session-ritual.prompt.md` and use the editor play button. Supply the issue input. The source checkout also has `audit-sweep.prompt.md`. |
| Copilot CLI | Explicitly request the file and supply its input, e.g. `copilot -p 'Follow .github/prompts/session-ritual.prompt.md for issue 568; use 568 for the issue input.'` |

Prompt files use the current `agent: agent` frontmatter and VS Code's native
`.github/prompts` directory. Check the Customizations editor for discovery in
the selected host/session; opening the file is also an explicit invocation path.
CLI `-p` sends a request to read the file; it does not claim native prompt-file
slash commands or automatic `${input:...}` substitution. To reuse a workflow as
a native CLI skill, follow that host's skill documentation separately.

The session prompt delivers all required features sequentially, verifying,
committing, pushing and updating progress after each, then continues through
review, repairs, approval, final validation, PR/green CI, merge and verified
closeout. Feature boundaries and compaction/resumption are not new authorization
boundaries. Explicit narrower requests or pauses and genuine blocks still apply;
see [Session scope](../.github/instructions/harness.instructions.md#1-session-scope).
The audit prompt only invokes the source-only driver and reports findings;
it never authorises remediation.

See the [VS Code prompt-file reference](https://code.visualstudio.com/docs/agent-customization/prompt-files)
for Local-session behaviour, and use the CLI's built-in help/documentation for
the installed build. Static frontmatter/link checks and fake-CLI boundary tests
protect structure and script behaviour; they do not establish model adherence or
cross-host reliability through a model execution benchmark.

## Runtime records

No runtime adapter setup is required. The harness emits its kept semantic spine
directly from lifecycle scripts, `scripts/lib/trace-lib.sh`, and
`scripts/log-handback.sh`.

Copilot tool, model, skill, and subagent analysis reads the runtime's native
records through
[`copilot-log-review`](../.github/skills/copilot-log-review/SKILL.md);
the harness no longer reconstructs those records into trace spans. The
authoritative boundary and schema are documented in
[observability-and-trace-schema.md](observability-and-trace-schema.md).
