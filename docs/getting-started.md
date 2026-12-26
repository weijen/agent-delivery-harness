---
title: Starting a New Project
description: Adopt the harness, configure local identity, and start issue-driven delivery.
---

Start with a GitHub repository. By the end of this guide, you will have
a separate working directory (Git worktree) for your first issue.

| What do you have? | Where to start |
| --- | --- |
| A new project based on the harness itself | [Clone it as your project root](#1-decide-how-to-adopt-the-harness). |
| An existing project without the harness | [Install from a harness checkout](#1-decide-how-to-adopt-the-harness). |
| A project that already has the harness | [Check tools and bind your account](#2-check-prerequisites). |
| An older installation to update | [Read the upgrade and conflict rules](#installer-options-and-upgrades) before changing files. |

For context, see the
[upstream README](https://github.com/weijen/agent-delivery-harness/blob/main/README.md) (overview and setup) and
[docs/HARNESS.md](HARNESS.md) (the full issue lifecycle).

## 1. Decide how to adopt the harness

The harness core is **language-agnostic** — it ships the issue lifecycle,
worktrees, gates, and PR closeout, and learns a language only through a profile
descriptor. There are two common ways to start:

- **Use this repository as the project root.** Clone it and start adding your
  code under `apps/`, `packages/`, or `infra/` as it lands. The harness scripts
  in `scripts/` and the profiles in `profiles/` stay where they are.
- **Copy the harness into an existing project.** Run the installer, whose default
  payload is enumerated in `scripts/install-harness.assets`. It copies lifecycle
  commands, profiles, core validation and its actual fixtures, discoverable
  `.github/` customizations, the adopter smoke workflow, current runtime contract docs
  and schemas, and `VERSION` identity. Files are copied verbatim from their
  selected source; a shared directory never makes an unclassified asset eligible.

  From the **harness checkout**, replace `/path/to/project` with the target
  Git checkout. Review the preview before writing. To reserve project files
  or install developer tools, read [installer options](#installer-options-and-upgrades)
  first.

  ```sh
  ./scripts/install-harness.sh /path/to/project            # dry run — prints copies and retired-asset removals
  ```

  If the proposed changes are correct, run:

  ```sh
  ./scripts/install-harness.sh /path/to/project --write    # copy missing assets; prune unmodified retired assets
  ```

  If the installer reports conflicts, [resolve them](#installer-options-and-upgrades)
  before continuing. Switch to your **project's main checkout**. Review the
  installed files and include `.harness-lock` when you commit them.

State the project's primary human user or expert in one line in `AGENTS.md`.
For example: `Primary users: the coordinators who triage service requests.`
If the role is not clear, derive it from the repository and record it in the
issue plan. Keep project specs, architecture and delivery plans under `docs/`,
and link them from `AGENTS.md`.

## 2. Check prerequisites

Check the tools for your project (see also the
[upstream README](https://github.com/weijen/agent-delivery-harness/blob/main/README.md#prerequisites)):

- macOS or Linux (Windows via WSL2 is untested).
- [GitHub CLI](https://cli.github.com/) authenticated — `gh auth login`. **Hard-required.**
- Git with commit signing configured (SSH or GPG).
- Bash, jq and ShellCheck for the harness checks.
- [Azure CLI](https://learn.microsoft.com/cli/azure/) (`az login`) only once
  Azure / Terraform work starts — run `REQUIRE_AZ=1 ./scripts/init.sh` then.
- Install the tools for the [profiles your project activates](#3-choose-a-language).
  For example, Python source **or configuration** can make
  [uv](https://docs.astral.sh/uv/) mandatory before you add another line of code.

### Bind the repository's GitHub identity

Every developer needs a local binding, even with just one account. Work in
the **main checkout**. Add `.github/harness-identity.env` to `.gitignore`
before creating the file. Never commit the binding or put a token in it.

If the file already exists, check its values instead of overwriting it.
Otherwise copy the template:

```sh
cp .github/harness-identity.env.example .github/harness-identity.env
```

Set `HARNESS_GH_ACCOUNT`, `HARNESS_GIT_NAME` and `HARNESS_GIT_EMAIL`.
If necessary, authenticate that account with `gh auth login --hostname github.com`.
Check that Git ignores the filled file and that it is untracked. Only the
placeholder `.github/harness-identity.env.example` belongs in version control.
An installer rerun appends the ignore rule only in a Git repository with
both a binding and a `.gitignore`. It does not create `.gitignore` for you.

**How account selection works.** A shared binding could select an account
that another developer cannot use, even if its values are public.
Lifecycle scripts mint the bound account's token with
`gh auth token --user` and inject it only into their own process. The harness
never runs `gh auth switch`; another repository can therefore use a different
account without changing global state. `start-issue.sh` (and an installer rerun when a
binding already exists) also sets repository-local Git author values and
account-qualified HTTPS origin routing. Main checkouts, linked worktrees and fresh
processes resolve this same binding through Git's shared common directory.
Worktree-local bindings and ambient account/token variables cannot override it;
do not copy a filled binding or credentials into worktrees.

Missing, placeholder, malformed, unreadable or symlinked bindings (including a
symlinked `.github` directory) fail closed before authentication. Correct the
binding in the main checkout, then rerun preflight. Unavailable, expired or
mismatched credentials also fail: use `gh auth login --hostname github.com` to
reauthenticate **the designated account**, never another logged-in account.
If a repository operation reports permission denied or repository not found,
verify that this same account has access to the configured origin; correct its
permissions or origin rather than trying another identity. No lifecycle command
falls back to the globally active account or switches global authentication.

The CI tool downloader (`scripts/install/install-ci-tool.sh`) is separate: it
downloads only its fixed public ShellCheck/uv release assets, verifies pinned
checksums and versions, and uses an explicitly supplied `GH_TOKEN` (or
`GITHUB_TOKEN`) service token, or an unauthenticated download if neither is set.
It does not load a developer binding, look up accounts or select another token
after a permission failure. Hosted runners need no human binding for this
download. This is not a bypass for issue-delivery repository operations, which
always require the canonical binding above.

## 3. Choose a language

Pick the language for your project's first surface. The harness ships profiles
for **Python and Node.js**; **Go, Java, and Ruby** are generator-supported
(scaffold on demand). Each is detected by a marker file and runs its own gates:

| Language | Status | Detect | Gates | Web framework hints |
| --- | --- | --- | --- | --- |
| **Python** | shipped | [Python source or configuration](../profiles/README.md#python-applicability-pythonprofilesh) | ruff format, ruff check, mypy, pytest (via `uv`) | FastAPI, Django, Flask |
| **Node.js** | shipped | `package.json` | prettier, eslint, optional tsc, test script (pnpm/npm) | Next.js, Express, NestJS |
| **Go** | scaffold skeleton | `go.mod` | gofmt, go vet, optional golangci-lint, go test | Gin, Echo, Chi, net/http |
| **Java** | scaffold skeleton | `pom.xml` / `build.gradle[.kts]` | optional Spotless, Checkstyle/PMD/SpotBugs, test (Maven/Gradle) | Spring Boot, Quarkus |
| **Ruby** | scaffold skeleton | `Gemfile` | standardrb or RuboCop, RSpec or Minitest, optional Sorbet/Steep | Rails, Sinatra, Hanami |

For Terraform work, use `REQUIRE_AZ=1` to require backend-disabled initialization
and validation in [each configuration directory](HARNESS.md#gates-and-sensors).
Optional preflight can skip uninitialized roots; it is not provisioning evidence. A
project can use multiple profiles. Check the preflight output for each one.
The upstream harness's Python evaluation source activates sync, ruff
and mypy. Pytest reports a skip when no Python tests are collected; the
evaluation oracle is exercised by its shell sensor.
Harness shell changes still require `shellcheck`.

See [profiles/README.md](../profiles/README.md) for the descriptor contract and
the full per-profile gate list, and
[docs/multi-language-profiles.md](multi-language-profiles.md) for the design.

## 4. Scaffold the profile (only if it is missing)

If your descriptor and Copilot instructions are present, [run preflight](#5-run-preflight).
Otherwise, from the project root, preview the files the generator would
create. This example uses `go`; substitute `python`, `node`, `java` or
`ruby` as needed.

```sh
./scripts/scaffold-language.sh go
```

To create missing files, run `./scripts/scaffold-language.sh go --write`.
It leaves identical files alone. If it reports a difference, review the
diff and keep any local changes you need. **Do not run `--update` as a
routine next step.** `./scripts/scaffold-language.sh go --update` shows
the diff and overwrites differing assets without waiting for approval.

The generator refuses unknown profiles, only
writes under `profiles/` and `.github/instructions/`, reports the gates the
profile adds to `init.sh`, and never touches the issue lifecycle scripts. To add
support for a language beyond the built-in five, follow
[docs/HARNESS.md § Adding or updating a language profile](HARNESS.md#adding-or-updating-a-language-profile).

## 5. Run preflight

Preflight checks your environment and runs the checks for each detected
language. It is not an interactive installer. If you work on the harness
source and your device blocks public package hosts, follow the
[managed device instructions](#managed-developer-devices-install-from-the-configured-python-feed)
instead of running the plain commands below.

```sh
./scripts/init.sh
```

For cloud, infrastructure or deployment work, use `REQUIRE_AZ=1 ./scripts/init.sh`
instead. On failure, fix the reported problem and rerun preflight.
On success, [start your issue](#6-start-your-first-issue).

GitHub authentication and detected quality-gate failures are hard failures.
Signing configuration warns in preflight; signing must still remain enabled
for delivery. Optional-tool/absent-surface skips are reported explicitly.

### Managed developer devices: install from the configured Python feed

In the **harness source repository**, configure your organization's approved
**default index for uv** before you start. Follow its workstation instructions.
`uv` does not inherit pip settings. An extra index alone can leave the public
default available. Install a project-compatible Python interpreter first.
From the checkout root, run:

```bash
./scripts/init.sh
```

Preflight calls the Python profile's `profile_sync`. A regular `uv sync` can
rewrite `uv.lock` when the default index changes. A frozen sync can still
request a public wheel URL recorded in the lock on a cache miss. `uv run` can
also sync before it starts a check. These paths do not identify the cause of
an endpoint alert or establish an npm request.

Local preflight and `./scripts/validation/python-gates.sh` instead check and
export all locked groups offline, without workstation index overrides. Then
`uv pip sync` uses your uv configuration and checks wheel hashes against the
export. Exact sync removes extra packages from this checkout's `.venv`.
The gates run frozen and offline. After setup, you can also run
`UV_FROZEN=1 UV_OFFLINE=1 ./scripts/init.sh` without feed access.
If the lock is stale, a wheel is missing or a hash fails, stop and correct
the problem. Do not add a fallback index or disable TLS verification.

This path is only for the harness's single-registry tool environment. Adopter
projects and CI retain their normal project sync. Keep developer feed URLs
and credentials out of shared files and locks. Managed CI needs its own
approved feed. npm and pnpm use separate registry settings.

## 6. Start your first issue

The harness is issue-driven. Create a GitHub issue with concrete acceptance
criteria. From the **main checkout**, substitute your issue number for `1`.
For cloud, infrastructure or deployment work, prefix the startup command
with `REQUIRE_AZ=1`.

```sh
./scripts/start-issue.sh 1    # runs preflight, then creates branch
                              # feature/issue-01-<slug> + an isolated worktree
```

If startup fails, correct the reported preflight or checkout problem before
trying again. On success, enter the path it prints. For a new worktree for issue 1:

```sh
cd .worktrees/issue-01
```

The root-anchored `/.worktrees/` ignore rule keeps these trusted, repo-local
worktrees out of the main checkout's status. Existing in-flight worktrees in
the historical sibling `<repo>-worktrees/issue-NN` layout remain discoverable
for resume and teardown; only newly created worktrees use `.worktrees/`.

On a managed device, repeat the [source bootstrap](#managed-developer-devices-install-from-the-configured-python-feed)
in a new harness source worktree before its first preflight.
From there, follow the central guide's [workflow stages](HARNESS.md#workflow-stages)
for roles, inputs, commands and evidence, including sequential feature delivery
through verified closeout and explicit narrower stopping points.
Use its [review/recovery flow](HARNESS.md#review-and-recovery) when review,
validation, CI or merge blocks. This page owns setup, not a second delivery procedure.

### Show the status

Ask your agent “show me the status” or run `./scripts/status.sh` from the
project root. It uses the project's GitHub account to find parents,
batches and issues labelled `large`. Open groups appear on the map. Expand
**finished** for links to completed groups and their parts. The command opens the page and prints a private
`file://` link. The fleet launcher prints the same link. No web server runs.

In this example, the team must finish the map before it can print the guide.

```mermaid
flowchart LR
  map["Draw the map<br/>Being built · #7"] --> guide["Print the guide<br/>Waiting · #8"]
  style map stroke:#b7791f,stroke-width:3px
  style guide stroke:#64748b,stroke-width:3px
```

Run the command again to reopen the page. `./scripts/status.sh stop` stops
updates. To include another checkout, stop updates, run
`./scripts/status.sh configure ../routes`, then start again. The command
prints the path to the [project settings](../.github/skills/project-status/references/text-file.md#read-issues-directly-from-github).
Keep `"issues": "auto"` for discovery or list issue numbers.

## 7. Subagent permissions

The harness uses one delivering agent plus the independent
`code-review-subagent`, and both invoke harness scripts on your behalf. Before
spawning subagents, establish the intended authorization mode explicitly — see
the layers below.

**Provenance key for this section:**
- **(Documented)** — per official GitHub Docs
  ([Copilot CLI tool approval](https://docs.github.com/en/copilot/how-tos/use-copilot-agents/use-copilot-cli)):
  when Copilot wants to use a tool that modifies or executes something in
  interactive mode, it asks for approval; the user may approve once, or approve
  for the running session with any options or any arguments for that tool.
- **(Observed on CLI 1.0.72-1, issue #319)** — behavior seen in this harness
  run but not guaranteed stable across CLI versions.
- **(Environment-specific)** — capability that varies by deployment, org
  policy, or configuration; verify locally.

**Observed symptom (CLI 1.0.72-1, issue #319):** if the conductor launches
several subagents and their tool-approval prompts are not surfaced (for example,
in a background or nested context), unanswered prompts queue up and create a
**permission denial storm** — the subagent retries, gets denied again, and the
issue run stalls silently with no work produced.

The harness documents three layers of permission control, from narrowest to
broadest. Choose the narrowest layer your environment supports. If behavior
differs from what is described, stop and resolve visible prompts rather than
falling back to `/allow-all`.

### Layer 1: Tool-level session approval (documented)

**(Documented)** When Copilot wants to use a tool that modifies or executes
something in interactive mode, it asks for approval. The user may approve that
tool once, or approve it for the rest of the running session — approval applies
with any options or any arguments for that tool within the session. This is the
built-in CLI mechanism per official GitHub Docs; no additional configuration is
required.

### Layer 2: Environment-specific exact-command allowlisting

**(Environment-specific)** Some Copilot environments, organization policies, or
deployment configurations may expose an exact-command or exact-script allowlist
capability. If your environment supports this, example harness entrypoints you
might scope include:

- `scripts/log-handback.sh` — logs conductor↔subagent handback events
- `scripts/validation/review-gate.sh` — runs the review gate checks

These are examples, not an exhaustive list — additional harness scripts may be
invoked depending on the issue workflow. Verify the exact configuration syntax
and available options in your environment's policy UI or documentation; this
guide intentionally provides no guessed configuration syntax because the
capability and its interface vary across environments.

### Layer 3: Explicit `/autopilot` handoff (observed operational authorization)

**(Observed on CLI 1.0.72-1, issue #319)** The `/autopilot` slash-command was
the operational authorization used in this harness run. Issuing `/autopilot` at
the conductor level before spawning subagents allowed the autonomous run to
proceed without per-tool prompts in that session. Official GitHub Docs list
`/autopilot` as a CLI slash-command but do not define its exact permission
semantics; behavior may vary across CLI versions.

The key requirement observed: the `/autopilot` handoff should happen before
subagents are spawned — not after a denial storm has already begun.

### What NOT to do: permanent blanket allow-all is an anti-pattern

**(Documented)** The CLI offers `/allow-all` (and the `--allow-all` launch flag)
for trusted situations — official docs acknowledge this exists. However, using
it as a **permanent standing configuration** across all sessions is an
**anti-pattern** for harness work:

- Defeats the principle of least privilege — any command a compromised or
  misbehaving agent emits will execute without review.
- Masks misconfiguration — you will never notice when a subagent tries an
  unexpected command because nothing is ever denied.

This harness prefers narrower session-scoped permission (Layer 1 or Layer 2) or
deliberate `/autopilot` handoff (Layer 3) over a permanent blanket allow-all.
If you encounter a permission denial storm, the correct fix is one of the layers
above, not a standing blanket rule.

## Installer options and upgrades

Run the installer from the harness checkout. Preview the changes as in
[step 1](#1-decide-how-to-adopt-the-harness). Read the ownership rules below
before writing. For an old Claude installation, remove its hook entries
manually before upgrading.

To update an existing installation:

```sh
./scripts/install-harness.sh /path/to/project --update   # apply safe changes; preserve adopter work; emit conflicts
```

For a first install with portable developer tools, add `--with-dev-sensors`
to the preview and use this command instead of the default write:

```sh
./scripts/install-harness.sh /path/to/project --write --with-dev-sensors  # portable developer/eval tools and sensors
```

The local owner-video skill is optional. Select it only when the project needs
owner-facing plan or completion videos. Add `--with-owner-video` to the install
command. Repeat the flag on upgrades to keep the skill installed. Without it,
unchanged skill files are candidates for removal only when the installer can
prove ownership. The default install does not copy the skill.

```sh
./scripts/install-harness.sh /path/to/project --write --with-owner-video
```

For the code walkthrough, update decision charts, and safety limits, see the
[installer reference](HARNESS.md#installer-reference).

The installer defaults to a dry run and leaves your project's own code in place. Each
successful install writes a trackable `.harness-lock` containing the upstream
SHA-256 installed for every managed path. On `--update`, that base classifies
differences before any per-file output: upstream-only changes are safe to
apply, adopter-only changes are kept, and both-changed files are preserved
with the rejected upstream diff beside them as `<path>.rej`. Conflicts exit
nonzero; once a rejection has been captured, the lock advances so an
unchanged repeat is adopter-only rather than reporting the same conflict.
A first upgrade from an older install with no lock conservatively treats every
differing managed file as a conflict.

**Tested upgrade skew: `v0.36.0` to `v0.37.3`.** The executable rehearsal
uses a lock-bearing `v0.36.0` install with five downstream-diverged managed files
matching the issue-49 layout. The first update preserved every adopter version
and wrote an adjacent `.rej` for the current upstream change; after the lock
advanced, a repeat update classified each as adopter-only and exited cleanly.
This is the range and divergence shape exercised, not a compatibility guarantee
for earlier or arbitrary versions.

Commit `.harness-lock` with the project. To permanently reserve paths for the
adopter, commit a `.harness-keep` file containing one shell-style path glob per
line (blank lines and `#` comments are ignored), for example:

```text
scripts/init.sh
docs/*.md
```

Matching paths are never created, overwritten, or pruned in any mode. Review
each `.rej`, merge any wanted upstream changes manually, then keep or remove
the rejection artifact according to the project's review policy. A tombstone
ledger removes retired harness assets only when they are proven unmodified;
modified retired files are preserved as rejected deletion conflicts. All
`.github/instructions/*` are installed, including the language-specific ones
(`python`, `terraform-azure`) — delete whichever you do not need.

Customizations use Copilot's native `.github/instructions/`, `.github/agents/`,
`.github/skills/`, and `.github/prompts/` directories. Upgrades remove old
`.copilot/` customization files only with matching installed lock ownership.
Modified or ownership-unknown old files are preserved with deletion conflicts;
`.harness-keep` continues to protect matching paths. Resolve these conflicts by
merging wanted changes into the corresponding native location, then retiring
the old copy deliberately. The installer never changes editor location settings.

A reduced payload also reconciles formerly shipped assets. Only a file whose
contents match its recorded `.harness-lock` base can be removed for exclusion.
Modified, protected, and ownership-unknown files survive; unknown ownership
remains a conflict even if the file happens to match today's source. `--write`
retains the previous base on a refusal. `--update` records a rejected deletion
beside the preserved file and remembers that exclusion, making an unchanged
repeat idempotent. Symlinked destinations are refused, not followed.

Layout upgrades use `layout_moves` in `docs/harness-contract.yml` to recognize
old paths even when their lock row is missing. The map identifies candidates;
it never substitutes for ownership proof. The `v0.45.2` rehearsal covers
default, developer and Claude profiles moving to `scripts/lib/` and
`scripts/validation/` and all five lifecycle implementations in `scripts/lifecycle/`,
plus the installer and scaffolder in `scripts/install/`,
including customized, protected and unknown-owner copies. Legacy Claude bundle
retirement requires matching installed lock ownership, even when file bytes
match a historical tombstone; unknown/modified copies remain with actionable
rejection patches, protected copies remain untouched, and adopter hook
settings are never changed. Documented public
`scripts/run-sensors.sh`, `scripts/init.sh`, `scripts/start-issue.sh`,
`scripts/create-pr.sh`, `scripts/merge-pr.sh` and `scripts/finish-issue.sh` remain thin compatibility
entrypoints; internal tools and sensors use their mapped paths.
The rehearsal exercises real legacy Claude-owned, modified, protected and
unknown-owner copies, preserves root docs/settings/environment sentinels,
and retains thirteen installer invocations across its three profiles.
Installed-source lifecycle, scaffolding and runner probes execute without a
source-checkout fallback, including nested failure propagation.

The default **adopter profile** installs product-neutral lifecycle and runtime
sensors but omits this repository's own release, infrastructure, archive,
evaluation-authoring, meta, and top-level documentation obligation sensors.
The shipped `tests/harness-dev-sensors.txt` classifies tests omitted by default;
`scripts/install-harness.assets` is the authoritative default selection.
`--with-dev-sensors` adds the portable developer assets enumerated in
`scripts/install-harness.dev.assets`: eval runners, validators, L0 manifests
and their sensors. This explicitly replaces the former all-maintainer-sensors
opt-in. Repository-specific release, history and documentation checks are
source-only; they remain in the harness repository and its complete CI.

The installed `.github/workflows/harness-smoke.yml` is selected from
`profiles/adopter-smoke.yml`. It validates installed shell files,
customization frontmatter, and the installed harness sensors without assuming
this repository's Python environment, release history, or L0 evaluation
authoring assets. When a pull request changes no harness file, the job skips the
harness's own tests, says so and still runs your own sensors. Commit
`.harness-lock`; without it every pull request runs all tests.
Keep your application's language gates in its own CI;
harness smoke is not a substitute for application tests. Developer opt-in
uses the same portable workflow, including its additional installed sensors.
Run `bash tests/evals/bin/run-l0-suite.sh` from the developer installation
to execute the bundled L0 evaluations; a blocking case exits nonzero.
Both modes require Bash, Git, jq and ShellCheck; neither requires the
maintainer Python project, release credentials or this repository's history.
Install developer mode from a source checkout or an existing developer
installation: a core-only install does not contain the extra payload.
Switching back to default reconciles developer assets under the same
ownership-safe upgrade policy, without deleting customized copies.
Environment examples are project-owned in both modes: the installer does not
distribute `.env.example` or delete existing adopter copies.

The former `--with-claude` option is retired and rejected explicitly. Neither
default nor developer installs include the Claude bundle. Before upgrading an
old Claude-enabled installation, remove its hook entries from your settings
manually. The retirement path inventory comes from
`scripts/install-harness.tombstones`, including when the source bundle is absent.
Upgrades prune unchanged bundle assets only with matching installed
lock ownership; customized, protected and unknown-owner copies are preserved.
The installer never creates, merges or overwrites `.claude/settings.json` or
`.claude/settings.local.json`.

### Payload audiences

| Audience | Assets and reason |
| --- | --- |
| Adopter | Exact manifest entries: lifecycle commands/libraries, profiles, current docs/contracts, discoverable guidance, core sensors, frontmatter validator, and the native-log fixtures those sensors actually read. |
| Portable developer opt-in | Exact additional manifest entries: eval runner/validator, L0 driver and manifests, and eval-authoring sensors. Generated fixtures use core sensors already installed. |
| Maintainer | Release/history and audit-sweep tooling, source-repository meta tests, evaluation runners/manifests/scorecards, research/archive docs, and maintainer CI/configuration. Not needed to operate a delivery worktree. |
| Retired source bundle | The Claude hook, guide, settings template and sensors formerly under `optional/runtime-adapters/` have been removed. Neither install profile distributes them; archive text and ownership history remain. |
| Project-owned | Root README/AGENTS, environment examples, runtime settings and debt records. Never imported from this repository as adopter state. |

The source repository retains its complete CI and evaluation suite. Historical
and optional citations in installed guidance point upstream instead of pulling
their entire directories into the default payload.

### Current script layout

The trace consistency implementation lives in `scripts/trace/`, with its
direct sensors in `tests/scripts/trace/`. The documented public
`scripts/check-trace-consistency.sh` entrypoint preserves both issue-number and
explicit-path modes; internal gate callers use the canonical implementation.
The semantic writer and Action Log renderer also live in `scripts/trace/`.
Their documented public `scripts/log-handback.sh` and `scripts/render-action-log.sh`
entrypoints preserve caller cwd, arguments and exit status. Internal rendering
calls use the canonical renderer; shared trace libraries remain in `scripts/lib/`.

Shared libraries live in `scripts/lib/`: source them as dependencies rather than
running them as commands. Validation commands live in `scripts/validation/`,
with their corresponding sensors in `tests/scripts/validation/`. For example,
use `./scripts/validation/review-gate.sh approve` for review approval.
The public `./scripts/run-sensors.sh` entrypoint forwards to the categorized
implementation and preserves its arguments and exit status.
It starts each sensor without the caller's lifecycle inputs: variables that begin
with `TRACE_`, `RELEASE_`, `REQUIRE_`, `ARM_`, `REVIEW_GATE_`, `SKIP_`, `POST_PR_`
or `CREATE_PR_`, and `ABANDONED`, `FORCE` and `DELETE_BRANCH`. A sensor that needs
one of them must set it itself.

Preflight, issue startup, issue status, PR publication, merge and closeout now live in `scripts/lifecycle/`, with their sensors
under `tests/scripts/lifecycle/`; `scripts/init.sh`, `scripts/start-issue.sh`,
`scripts/issue-status.sh`, `scripts/create-pr.sh`, `scripts/merge-pr.sh` and `scripts/finish-issue.sh`
remain their stable public entrypoints. Startup refuses invocation through a
linked checkout before creating state; its public and canonical paths work from
an unrelated invocation directory.
Publication preserves the caller's Git checkout and relative arguments.
Merge preserves that checkout too, including green-CI gating and worktree-safe cleanup.
Closeout also anchors to its invoked checkout and refuses linked-checkout entry
before migrating progress or removing a worktree.
The installer and language scaffolder now live in `scripts/install/`, with their sensors under
`tests/scripts/install/`, behind the stable `scripts/install-harness.sh` and
`scripts/scaffold-language.sh` entrypoints.
Both run from their own installed source without a source-checkout fallback.
Exact manifests and the tombstone ledger retain their `scripts/install-harness.*`
data paths. The source-only audit command lives at `scripts/maintenance/audit-sweep.sh`,
with its sensor under `tests/scripts/maintenance/`; it is excluded from both adopter
profiles and has no flat compatibility wrapper. The source-only tombstone checker
also lives in `scripts/maintenance/`, with its history/exclusion/workflow sensors
under `tests/scripts/maintenance/` and no flat wrapper. Version synchronization
also lives in `scripts/maintenance/`, with release sensors in the matching test
category. Its PSR build command operates on caller cwd and has no flat wrapper;
release tooling remains excluded from both adopter profiles.
See the [upstream script structure policy](https://github.com/weijen/agent-delivery-harness/blob/main/docs/scripts-language-policy.md) and the exact
`layout_moves` identities in [the harness contract](harness-contract.yml).

## Where to go next

- The project's own `AGENTS.md` — its map for agents and contributors; the installer does not overwrite it.
- [docs/HARNESS.md](HARNESS.md) — the full issue lifecycle and CI boundary.
- [profiles/README.md](../profiles/README.md) — the profile descriptor contract.
- [Upstream evaluation tooling](https://github.com/weijen/agent-delivery-harness/blob/main/docs/eval-tooling.md) — implemented maintainer commands and contracts, not a default install dependency.
