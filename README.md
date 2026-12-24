# Agent Worktree Harness

The harness gives an agent a separate working directory (a Git worktree)
for each GitHub issue. You can see what changed, which checks passed and
where to resume. Before a pull request can merge, the work must pass
independent review, local checks and CI.

| If you want to... | Start here |
| --- | --- |
| Use the harness in your project | [Choose an installation path](docs/getting-started.md). |
| Work on this repository | Read [AGENTS.md](AGENTS.md), then [set up your checkout](#first-time-setup). |
| Start, resume or recover an issue | [Find your stage in the lifecycle](docs/HARNESS.md#lifecycle). |
| Run an issue from VS Code or the CLI | [Choose the Copilot prompt for your host](docs/github-copilot.md#running-the-task-prompts). |
| Evaluate the harness | [Run the maintainer tools](docs/eval-tooling.md). |
| Check whether a change triggers a release | [Look up the commit type](docs/RELEASING.md#how-an-automatic-release-happens). |

## Sensitivity

> Do not commit customer-supplied or confidential material such as raw media,
> screenshots, decks, exports, secrets, or local environment files. See
> [.gitignore](.gitignore) for the default suppression patterns.

## Language profiles

One project can use several languages. `./scripts/init.sh` checks which
ones it finds and runs the checks in each installed `profiles/<id>.profile.sh`.
Python and Node.js profiles ship with the harness. For Go, Java or Ruby,
[preview and create the missing profile](docs/getting-started.md#4-scaffold-the-profile-only-if-it-is-missing)
before relying on preflight. A skipped check tells you nothing about the code.

| Profile | Status | Detect | Gates |
| --- | --- | --- | --- |
| **Python** | shipped | Python source or [project configuration](profiles/README.md#python-applicability-pythonprofilesh) | ruff format, ruff check, mypy, pytest (via `uv`) |
| **Node.js** | shipped | `package.json` | format, lint, conditional typecheck, tests (pnpm/npm scripts or tool fallbacks) |
| **Go** | scaffold skeleton | `go.mod` | gofmt, go vet, go test |
| **Java** | scaffold skeleton | `pom.xml` / `build.gradle[.kts]` | Spotless, Checkstyle and tests via `./mvnw`; adapt the skeleton for Gradle |
| **Ruby** | scaffold skeleton | `Gemfile` | Standard Ruby and RSpec via `bundle exec` |

For Terraform (`*.tf` or `*.tf.json`), [check which roots preflight validates](docs/HARNESS.md#gates-and-sensors).
Optional runs can skip uninitialized roots. See
[profiles/README.md](profiles/README.md) for the descriptor contract and
[docs/HARNESS.md](docs/HARNESS.md) for how to add a profile with
`./scripts/scaffold-language.sh`. **Azure AI Foundry**, **Terraform**, and
similar stacks are optional layers an adopting project enables when it needs
them — they are not required by the harness itself.

## Prerequisites

- macOS or Linux (Windows via WSL2 untested).
- [GitHub CLI](https://cli.github.com/) — `gh auth login`. **Hard-required.**
- Git with commit signing configured (SSH or GPG).
- Bash with the `mapfile` builtin, jq and ShellCheck for harness checks.
  On macOS, the system Bash 3.2 lacks `mapfile`.
- [Azure CLI](https://learn.microsoft.com/cli/azure/) — `az login`. Required
  once Foundry / Terraform work starts (`REQUIRE_AZ=1 ./scripts/init.sh`).
- [uv ≥ 0.11.9](https://docs.astral.sh/uv/getting-started/installation/) and
  Python 3.14 or later for this repository's [evaluation tools](pyproject.toml).

## First-time setup

Check the [prerequisites](#prerequisites). For a repository that already
contains the harness, replace `<owner>` and `<repo>` with its GitHub details.

```sh
git clone https://github.com/<owner>/<repo>.git
cd <repo>
```

[Bind your GitHub account](docs/getting-started.md#bind-the-repositorys-github-identity)
in the main checkout, even if you use only one account. Never put a token
in the binding or commit it.

If your device blocks public Python packages, use the
[managed setup for this source repository](docs/getting-started.md#managed-developer-devices-install-from-the-configured-python-feed)
instead of the plain preflight below. For cloud, infrastructure or deployment
work, prefix preflight and issue startup with `REQUIRE_AZ=1`.

```sh
./scripts/init.sh
```

Preflight checks your environment; it is not an interactive installer.
If it fails, follow the reported fix and rerun it. An absent or dormant
surface can produce a skip, not a passing test. When preflight succeeds,
[start your first issue](docs/getting-started.md#6-start-your-first-issue).

## Quality gates

`./scripts/init.sh` runs the gates for whatever language surfaces it detects,
driven by the profile descriptors — there is no single "primary" language.
This repository's Python evaluation source activates sync, ruff and mypy.
The harness reports a skip when pytest collects no tests; the evaluation oracle
is exercised by its shell sensor. Shell gates remain required, and Terraform
gates apply only when a project has a Terraform surface.

```sh
shellcheck scripts/*.sh               # top-level scripts only
```

For the recursive shell checks used in CI, run:

```sh
./scripts/validation/check-shell.sh syntax
./scripts/validation/check-shell.sh lint
```

markdownlint is optional docs hygiene, not a required harness gate — run it ad hoc
if you want Markdown style feedback:

```sh
markdownlint-cli2 'docs/**/*.md' '*.md'   # uses .markdownlint-cli2.jsonc
```

To investigate a Python failure, run the relevant check in the configured
environment. These examples are individual checks, not a substitute for
the [shared validation run](docs/HARNESS.md#shared-test-execution-budget):

```sh
uv run ruff format --check .   # auto-format check
uv run ruff check              # lint
uv run mypy --strict .         # strict type-check
uv run pytest -q               # exits 5 if no tests are collected
```

For Node.js and other languages, check the
[profile reference](profiles/README.md) for required tools and optional checks.

## Harness smoke workflow

The repository has a GitHub Actions workflow at
[.github/workflows/harness-smoke.yml](.github/workflows/harness-smoke.yml). It
sets up `uv` and syncs the Python environment, runs the Python profile gates
(`ruff format --check`, `ruff check`, `mypy`, `pytest`) and checks shell
syntax, ShellCheck results and Copilot agent, skill and prompt frontmatter.
CI runs the applicable sensors from `tests/scripts/` and `tests/meta/`, including L0
functional checks, without a separate full evaluation run.
A green run is a hard precondition for merge,
enforced via [scripts/merge-pr.sh](scripts/merge-pr.sh). It is not CI/CD
delivery, a deployment pipeline, or GitHub auto-merge; a repo admin may
additionally enable a branch-protection required check on `main`.

## Project Layout

```text
.github/             # Copilot instructions, prompts, agents, skills, and workflows
.github/workflows/   # harness smoke, Python lock integrity and releases
docs/                # harness lifecycle and project-specific docs
profiles/            # language descriptors, profile contract and adopter smoke workflow
schemas/             # machine-readable trace schema
scripts/             # harness shell entrypoints and shared shell library
tests/               # harness regression sensors
```

All harness shell entrypoints live under `scripts/`; the repository root should not contain `.sh`
entrypoint copies. Product repositories that adopt this harness can add their own `apps/`,
`packages/`, and `infra/` directories when runnable code or deployment assets land.

## Where to go next

- **Starting a new project** — follow
  [docs/getting-started.md](docs/getting-started.md) to adopt the harness, pick a
  language, scaffold its profile, and start your first issue.
- **Project contract docs** — keep requirements, architecture, validation
  plans and milestones under `docs/`. Link them from the repository map.
- **Implementation status** — GitHub issues own requirements; local per-issue
  `.copilot-tracking/issues/issue-NN/` records progress, not a repo-wide docs journal.
- **Agents working on issues** — read [AGENTS.md](AGENTS.md) and follow the
  harness lifecycle in [docs/HARNESS.md](docs/HARNESS.md) and
  [.github/instructions/harness.instructions.md](.github/instructions/harness.instructions.md).
