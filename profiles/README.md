# Harness language profiles

Use this reference to change the checks for a language. If you just want
to enable a language, [check how preflight selects it](../docs/multi-language-profiles.md#current-profile-workflow)
first. A descriptor describes the checks; it does not register a new
language with `scripts/init.sh`.

1. Check `profiles/<id>.profile.sh`. The harness ships `python` and `node`.
   For `go`, `ruby` and `java`, generate a starting descriptor (#274).
2. Preview the descriptor and instruction file with `scripts/scaffold-language.sh <profile>`.
   Use `--write` for missing files. Use `--update` only to replace local
   versions: it prints the diff and overwrites differing files. The generator
   writes skeletons, not copies of the shipped Python and Node.js profiles.
   It is idempotent and never edits the lifecycle scripts.
3. Compare the descriptor with the [file format](#file-format) below.
   Run `./scripts/init.sh` in the project and check the reported language,
   dependency sync and gate results. Preflight calls `profile_sync` only for
   Python. If a check skipped, find out why before relying on it.

**Test time.** Use `scripts/validation/validate.sh` to run profiles and
sensors under [one budget](../docs/HARNESS.md#shared-test-execution-budget).
The hard limit is 900 seconds; 600 seconds is a target. `init.sh` wraps the
`test` slot. Shipped and generated test commands also enforce the limit
when called directly. Separate sync, build and static checks do not count.
Preparation inside a test, including Go or Maven compilation, does.

For Python, `python-gates.sh static` checks formatting, lint and types.
`all` adds tests. Source CI runs the tests once in the shared sensor session.

CI installs pinned ShellCheck and uv with
[`scripts/install-ci-tool.sh`](../scripts/install-ci-tool.sh) on Linux x86_64.
The installer downloads fixed GitHub REST release assets, verifies SHA-256 on
every download and cache hit, and checks the binary version before exposing its
PATH. Downloads have at most three attempts with a 20-second request limit.
Corrupt archives and permanent HTTP errors fail explicitly. SHA-pinned cache
actions retain tool archives and applicable uv dependencies; no test gate or
shared test budget is bypassed.

## File format

This is the descriptor interface introduced with Python in #35.
`scripts/init.sh` sources the Bash file `<id>.profile.sh`, reads its variables
and calls its functions. Python supplies its own applicability function.
For the other languages, preflight checks marker files explicitly.

A descriptor declares these **Profile Interface** fields:

| Field | How it is expressed | Purpose |
| --- | --- | --- |
| `id` | `PROFILE_ID` | Stable profile name (`python`, `go`, `node`, `java`, `ruby`). |
| `detect` | `PROFILE_DETECT` + `profile_detect()` | Surface metadata/helper; Python preflight and direct gates share this applicability function, while other preflight surfaces use explicit markers. |
| `variants` | `PROFILE_VARIANTS` | Optional variants (e.g. pnpm vs npm). Empty in generated skeletons. |
| `sync` | `PROFILE_SYNC_*` + `profile_sync()` | Optional dependency synchronization command and its OK/FAIL/FIX messages. |
| `format_check` | gate slot `format_check` | Optional formatting check command. |
| `lint` | gate slot `lint` | Optional lint command. |
| `typecheck` | gate slot `typecheck` | Optional type-check command. |
| `test` | gate slot `test` | Optional test command. |
| `ci_signatures` | `PROFILE_CI_SIGNATURES` | Advisory preflight grep patterns. Comments can match and wrappers may not. Use [project check declarations](../docs/HARNESS.md#project-ci-coverage-gate) to identify required jobs; signatures never prove execution. |
| `tool_requirements` | `PROFILE_TOOL_REQUIREMENTS` | Tool name. Only Python preflight reads this field. |
| `instructions` | `PROFILE_INSTRUCTIONS` | Path for the matching Copilot instruction file, which may need scaffolding. |
| `frameworks` | `PROFILE_FRAMEWORKS` | Web-framework hints, not requirements. |

### Gate slots

Quality gates are declared as an ordered array:

```bash
PROFILE_GATES=(format_check lint typecheck test)
```

Each slot `<g>` provides:

- a command function `profile_gate_<g>` (exit 0 = pass);
- three message strings `PROFILE_GATE_<g>_OK`, `PROFILE_GATE_<g>_FAIL`, and
  `PROFILE_GATE_<g>_FIX` (the remediation hint).

`scripts/init.sh` iterates `PROFILE_GATES` in order, runs each function, and
reports OK, SKIP or FAIL with a fix.

### Empty-slot rule

Empty gate slots are valid. A language without a separate type-check or format
command simply omits that slot from `PROFILE_GATES`. The Go, Java and Ruby
skeletons omit `typecheck`; Ruby also omits `format_check`.
`PROFILE_VARIANTS` may also be empty for a language
with a single package manager (as Python's `uv`).

### Optional gates that SKIP

A gate function may return exit code **2** to signal SKIP — the gate's tool or
project script is absent, so the gate is reported as a warning rather than a hard
failure. `scripts/init.sh` reads `PROFILE_GATE_<g>_SKIP` for the skip message.
Any other non-zero exit is a failure. The Python wrapper maps pytest's
no-tests status 5 to a skip and mypy's usage status 2 to a failure.
`python-gates.sh static` and `all` fail on ruff status 2, but preflight
reports that status from an individual gate as a skip.

## Python applicability (`python.profile.sh`)

Python source (`*.py` or `*.pyi`), package-project metadata, build configuration,
or ruff/mypy/pytest configuration activates the profile. Source discovery
excludes dependency environments, other issue worktrees and local tracking.
A non-package uv environment (`[tool.uv] package = false`) containing only
release metadata and dormant tool dependencies does not activate product gates.
The harness source repository has a non-package environment **and** Python
evaluation code. That code activates the checks. Detection does not depend
on a repository name or a custom opt-out flag.

Preflight, CI-coverage detection and `python-gates.sh` share the descriptor.
Without an applicable surface, the direct `all` command reports a skip without
invoking uv; individual gate commands return the existing skip status 2.
Discovery errors fail visibly. Lock integrity and release tooling remain
separate obligations, not evidence that Python product gates should run.

Typechecking preserves configured `files`, `packages` or `modules` from mypy's
project configuration files. Without targets, actual source activates `mypy .`;
without any mypy configuration it also enables `--strict`. The gate parses
configuration in the uv environment, reports malformed configuration, and
never treats mypy's exit 2 usage error as an empty-input success. A genuine
absence of source and configured targets is reported before invoking mypy.

## The Node.js profile (`node.profile.sh`)

The Node descriptor exercises three optional mechanisms of the format:

- **Load-bearing variants.** `PROFILE_PM` resolves to `pnpm` when a
  `pnpm-lock.yaml` exists or `package.json`'s `packageManager` field names pnpm,
  and `npm` otherwise. The package manager drives both the surface label
  (`Node surface detected (package.json, <pm>)`) and declared project scripts
  (`<pm> run <script>`).
- **Conditional gate slot.** `typecheck` is included only for TypeScript
  projects — detected via `tsconfig.json`, a `typecheck` script, or `*.ts`
  files within three levels of the root, excluding `node_modules`, `dist`,
  `build` and `.next`. JS-only projects omit the slot (empty-slot rule), so
  `PROFILE_GATES` is `(format_check lint test)` instead of
  `(format_check lint typecheck test)`.
- **Optional gates that SKIP.** `format_check`, `lint`, and `typecheck` prefer
  the project's declared script. If the script is absent, they fall back to
  `prettier`/`eslint`/`tsc`. The `test` gate falls back across
  `vitest` → `jest` → `node --test`. A gate returns 2 if no fallback is
  available or a declared script's package manager is missing.

Because Node's metadata would clobber the shared `PROFILE_*` globals, `init.sh`
sources `node.profile.sh` **late** — after the Python gate loop has run — and
reads the surface label up front via a one-shot subshell source.

## The Go profile (generator-supported, `go.profile.sh`)

Go is **generator-supported**: `go.profile.sh` is not shipped — run
`scripts/scaffold-language.sh go --write` to generate it. The skeleton uses
three gates without package-manager variants:

- **No `typecheck` slot.** `PROFILE_GATES` is
  `(format_check lint test)` — compilation via `go vet` / `go test`
  covers type checking, so a separate typecheck slot is omitted.
- **Single toolchain.** `PROFILE_VARIANTS` is empty; Go has one toolchain.
- **Non-mutating format check.** `format_check` runs `gofmt -l .` (list mode) so
  validation never rewrites files; a non-empty listing fails the gate and the FIX
  hint points at `gofmt -w .`.
- **Lint and tests.** The gates run `go vet ./...` and `go test ./...`.
- **Framework hints.** `PROFILE_FRAMEWORKS` lists `Gin Echo Chi net/http`
  without forcing any framework.

Like Node, the Go descriptor is sourced **late** so its `PROFILE_*` globals do
not clobber Python's before the Python gate loop runs.

## The Ruby profile (generator-supported, `ruby.profile.sh`)

Ruby is **generator-supported**: `ruby.profile.sh` is not shipped — run
`scripts/scaffold-language.sh ruby --write` to generate it. The skeleton
sets `PROFILE_GATES=(lint test)` and does not select tools from the Gemfile:

- **Lint.** `bundle exec standardrb` checks style.
- **Tests.** `bundle exec rspec` runs the suite.
- **Prerequisites.** Preflight skips the Ruby gates if `ruby` is absent.
  The generated commands require Bundler and both tools in the project bundle.
- **Framework hints.** `PROFILE_FRAMEWORKS` lists `Rails Sinatra Hanami` without
  forcing any framework.

The surface label is `Ruby surface detected (Gemfile)`. Like Go
and Node, the Ruby descriptor is sourced **late** so its `PROFILE_*` globals do
not clobber Python's before the Python gate loop runs.

## The Java profile (generator-supported, `java.profile.sh`)

Java is **generator-supported**: `java.profile.sh` is not shipped — run
`scripts/scaffold-language.sh java --write` to generate it. The skeleton
sets `PROFILE_GATES=(format_check lint test)`.

- **Detection.** Preflight recognizes `pom.xml`, `build.gradle` and
  `build.gradle.kts`. The skeleton itself declares `pom.xml`.
- **Build tool.** All three gates call `./mvnw`. Adapt the descriptor for
  Gradle or a project without the Maven wrapper.
- **No typecheck slot.** The `test` task compiles the sources, which exercises
  the type checker — so there is no separate `typecheck` gate (empty-slot rule).
  The test command is `./mvnw -q test`.
- **Format and lint.** The gates run `./mvnw -q spotless:check` and
  `./mvnw -q checkstyle:check` without first checking for the plugins.
- **Framework hints.** `PROFILE_FRAMEWORKS` lists `Spring-Boot Quarkus` without
  forcing either framework.

The surface label is `Java surface detected (pom.xml)`. Like
the Go/Node/Ruby descriptors, the Java descriptor is sourced **late** so its
`PROFILE_*` globals do not clobber Python's before the Python gate loop runs.

- Prefer project-local declarations over global defaults (e.g. Node uses pnpm
  only when the project declares it).
- Keep descriptors `bash` 3.2-compatible and `shellcheck`-clean.
- `instructions` and `frameworks` are metadata. Preflight does not use them
  to select gates.
