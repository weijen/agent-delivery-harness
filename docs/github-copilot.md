# GitHub Copilot

To work on an authorized issue, [run the session prompt](#running-the-task-prompts).
If the prompt or a project instruction is missing, check what your host
discovered in this checkout. To investigate a past run, use
[runtime records](#runtime-records).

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

- **CLI:** Run `copilot instruction list --json` in the checkout. The list
  excludes host-projected instructions. The CLI also reads the project's
  root `AGENTS.md`; the installer leaves that map to the project.
- **VS Code:** Open **Chat: Open Customizations**. Check the instructions,
  agents, skills and prompts for the selected workspace.

Follow the links in the entry point. Discovery does not load every linked
file or prove the model followed it. You do not need duplicate copies or
custom editor paths. Keep personal `~/.copilot/` settings and runtime
records separate from project assets.

For reader-focused documents, request the
[`document-writing` skill](../.github/skills/document-writing/SKILL.md). It
guides document type, format, diagrams and ASD-STE100 verification; use it
alongside any applicable format-specific skill.

For Azure Boards, Repos or Pipelines tasks, the optional
[`azure-devops` skill](../.github/skills/azure-devops/SKILL.md) provides
project-agnostic operations guidance. It does not replace the GitHub lifecycle
or grant authority to change Azure DevOps resources.

Both installer profiles ship the entry point, lifecycle, workflow guide and
session prompt. Normal installer reconciliation preserves differing adopter
instructions and reports conflicts; resolve those by incorporating the routing
links into the project's existing instructions rather than overwriting them.

## Running the task prompts

Use the issue number you are authorized to deliver. Replace both occurrences
of `568` in the CLI example. If you want only a plan, a review or one feature,
say so in the request. For a read-only question, skip the session prompt.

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

For work that is too big for one session, see
[parent and child issues](parent-issues.md).

By default the prompt covers the [whole lifecycle](HARNESS.md#lifecycle),
not just the first feature. The agent verifies, commits and pushes each
feature, updates progress and continues through review, approval, final
validation, publication, green CI, merge and verified closeout. For required
repairs or a blocked step, follow [review and recovery](HARNESS.md#review-and-recovery).
Resuming work or compacting context does not change the authorized scope.
Explicit limits, pauses and genuine blocks still apply;
see [Session scope](../.github/instructions/harness.instructions.md#1-session-scope).
The audit prompt only invokes the source-only driver and reports findings;
it never authorises remediation.

The source checkout also has a `harness-doctor` skill, which is not installed in
adopter projects. It checks whether prompts, instructions and harness code are
outdated or contradict each other. It runs only when you ask, and it only reports.
Ask for `harness-doctor prompt-audit`, `harness-doctor harness-audit`, or
`harness-doctor` for both.
Select a strong model first. In a test on this repository, a small model checked
only part of the instructions and missed problems that a larger one found. Read
**Incomplete checks** before you treat a report as complete.

See the [VS Code prompt-file reference](https://code.visualstudio.com/docs/agent-customization/prompt-files)
for Local-session behaviour, and use the CLI's built-in help/documentation for
the installed build. Static frontmatter/link checks and fake-CLI boundary tests
protect structure and script behaviour; they do not establish model adherence or
cross-host reliability through a model execution benchmark.

## Runtime records

To check which lifecycle steps ran, read the harness trace. Lifecycle
scripts, `scripts/lib/trace-lib.sh` and `scripts/log-handback.sh` write it
directly. You do not need a runtime adapter.

Copilot tool, model, skill, and subagent analysis reads the runtime's native
records through
[`copilot-log-review`](../.github/skills/copilot-log-review/SKILL.md);
the harness no longer reconstructs those records into trace spans. The
authoritative boundary and schema are documented in
[observability-and-trace-schema.md](observability-and-trace-schema.md).
