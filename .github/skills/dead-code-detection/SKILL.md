---
name: dead-code-detection
description: 'Identify unused code and configuration, trace semantic reachability, and assess whether removal is safe.'
argument-hint: 'scope, language, suspected files, entrypoints, runtime commands, optional risk tolerance'
---

# Dead Code Detection

## Goal

Find code that is dead in more than one sense:

- Unused definitions: functions, classes, methods, modules, imports, variables, exports, routes, commands, or config entries with no remaining legitimate reference.
- Syntactically unreachable code: statements after unconditional `return`, `raise`, `throw`, `break`, `continue`, impossible loops, constant-false branches, duplicate cases, or compiler/type-checker proven unreachable paths.
- Semantically unreachable code: code that is referenced somewhere but cannot be reached from real runtime entrypoints because no execution path, configuration, feature flag, route, dependency injection binding, state machine transition, role, platform, or dispatch path can call it.
- Dynamically dead code: code not executed by representative tests, evals, traces, telemetry, or branch coverage, especially when static references exist only through wrappers, registries, mocks, tests, migrations, or obsolete adapters.
- Oxbow code: retained legacy compatibility or historical code that may still be intentionally shipped; classify separately instead of deleting by default.

> Apply the shared audit conventions in `.github/skills/_audit-conventions.md` (exclusions, "search broadly / judge narrowly", implementation-usefulness priority decisions using the Fix now / Plan first / Defer-accept grading vocabulary, and the report shape) before auditing. This priority grading is separate from severity, and the priority decision does not override severity.

## Core Principle

Treat dead-code detection as evidence gathering, not a single-tool verdict. Static unused-symbol tools find name-level clues; reachability requires control-flow, data-flow, entrypoint, configuration, runtime, and test/telemetry evidence. Do not recommend deletion unless the finding has a clear reason, a verified absence of legitimate entrypoints, and a validation path.

## Procedure

1. Define scope and risk.
   - Identify language, packages, deploy targets, public APIs, generated/vendor files, tests, scripts, CLIs, workers, scheduled jobs, route handlers, plugin registries, config files, migrations, and feature flags.
   - Ask only if the scope or deletion risk is unclear. Otherwise infer from the repo and continue.
   - Treat the request as report-only unless the user explicitly authorizes removal. Do not infer permission to delete from finding confidence or usefulness.

2. Inventory runtime entrypoints.
   - List application startup files, routes, CLIs, job schedulers, message/queue handlers, plugin registration, dependency injection containers, framework decorators, config-driven handlers, and `__main__` or package exports.
   - Include non-production entrypoints separately: tests, evals, examples, migrations, benchmarks, admin scripts, and generated clients.
   - Mark public API surfaces and extension points as protected until proven internal.

3. Use existing evidence and scoped checks.
   - Review relevant existing lint, type, build, and test results before running a check.
   - Run a project-native check only when it can resolve a specific in-scope reachability question or is required for explicitly authorized removal. Do not start a blanket lint, type, build, test, or coverage pass merely because tools exist.
   - Inspect config for enabled rules such as unreachable-code, unused exports, no-unused-vars, dead-code, tree-shaking, strict type checking, or branch coverage.
   - Treat the checks below as options, not a checklist. Select only the checks that fit the language and question.
   - For Python, prefer existing `ruff`, `pyright`, `mypy`, `pylint`, `vulture`, `coverage`, or project task wrappers if present.
   - For TypeScript/JavaScript, prefer existing `tsc`, ESLint `no-unreachable`/unused rules, `ts-prune`, `knip`, bundler tree-shaking reports, and coverage.
   - For compiled languages, prefer compiler warnings, link-time unused reports, static analyzers, and coverage tooling already configured.
   - Record the exact commands actually run and their outcomes. Identify any required check that could not run and why; a missing required check is not a pass. Keep suggested validation separate from executed checks.

4. Static pass: unused definitions and impossible syntax.
   - Search definitions and references with language-aware tools when available; fall back to `rg` only as a clue.
   - Look for unused imports, private methods, unexported helpers, local variables, duplicate conditions, impossible pattern matches, always-true/false guards, code after unconditional terminators, and unreachable exception or match cases.
   - In Python, useful checks include `vulture --min-confidence 100`, `mypy --warn-unreachable`, Pylint `unreachable`, and coverage branch reports. Lower-confidence Vulture findings need manual review because dynamic dispatch and decorators often create false positives.
   - Separate test-only reachability from production reachability. Code referenced only by tests may still be production dead.

5. Semantic reachability pass: referenced but never callable.
   - Build a call/dispatch map from real entrypoints to candidate code.
   - Trace decorators, routing tables, DI registration, plugin/config registration, event names, queue topics, command names, RPC endpoints, state machine transitions, strategy maps, feature flags, environment gates, and platform gates.
   - For each suspicious referenced symbol, answer: who can call it, under what runtime condition, with what config value, in which deployment target, and through which user/system action?
   - Flag code as semantically dead when references are only from unreachable parents, obsolete registries, tests/mocks, docs/examples, migration shims no longer invoked, disabled flags with no enabling path, or fallback branches whose preconditions cannot occur.

6. Dynamic evidence pass.
   - Prefer existing representative tests, evals, integration flows, smoke tests, coverage, and telemetry as evidence.
   - Apply the scoped execution rule in step 3 when deciding whether to run a test, eval, integration flow, smoke test, or coverage check. Do not start a blanket suite or coverage pass merely because tooling exists.
   - When branch coverage is available, use it to find partial branches where statement coverage is green but one branch destination is never taken.
   - Compare coverage gaps against entrypoint and config analysis. Low coverage alone is not dead-code proof; it is a prompt to inspect runtime paths.
   - When available, inspect production telemetry, route access logs, tracing spans, feature-flag analytics, command metrics, or plugin invocation counts. Treat lack of telemetry as supporting evidence only after verifying instrumentation coverage.

7. Classify each finding.
   - `Confirmed dead`: no legitimate static reference and no runtime entrypoint; or syntactically unreachable by language/compiler rules.
   - `Semantically unreachable`: referenced, but all callers are unreachable, disabled, obsolete, test-only, or blocked by impossible config/state.
   - `Probably dead`: strong static/dynamic evidence but one unresolved dynamic mechanism remains.
   - `Oxbow/intentional`: legacy, compatibility, regulatory, migration, generated, public API, or extension-point code retained intentionally.
   - `False positive`: framework magic, reflection, dynamic import, serialization, decorators, DI, external callers, public API, generated code, or operational script explains reachability.

8. Verify before deletion.
   - Enter this procedure only when the user explicitly authorized removal. For audit-only requests, make no edits and stop at findings, uncertainty, and suggested validation.
   - For authorized removal, use the smallest coherent slice and run the checks required by project policy and those needed to validate the affected behavior or runtime boundary. Reuse evidence that still applies; do not rerun checks without a specific need.
   - If a required check cannot run, report the limitation and do not describe the removal as fully verified.
   - If deletion touches public API, config schema, database migrations, infrastructure, auth, security, or external integrations, escalate risk and ask before proceeding.
   - Do not delete oxbow/intentional code unless the user explicitly approves the product or compatibility decision.

9. Report results.
   - Lead with high-confidence findings and exact file/function references.
   - For each finding include classification, evidence, likely impact, suggested action, and suggested validation when useful. State separately which checks actually ran.
   - Group unresolved suspects separately from deletion-ready findings.
   - Mention tool limits and false-positive risks, especially for dynamic languages and framework-driven code.

## Evidence Checklist

For each candidate, collect as many as apply:

- Static tool output or compiler/type-checker warning
- Definition location and all references
- Runtime entrypoint chain, or absence of one
- Config/feature-flag/deployment condition that enables or blocks it
- Coverage or branch coverage evidence
- Telemetry/log/trace evidence if available
- If removal was explicitly authorized, tests or smoke flows run after removal
- Reason it is not generated/vendor/public compatibility code

## Implementation-Usefulness Nuance

For dead-code findings, **Fix now** means **Delete now** only when the user explicitly authorized removal, evidence is conclusive, removal is bounded, and validation is clear; otherwise use **Plan first** or **Defer-protect**.

**The decision does not override classification or evidence.** A high usefulness score
never licenses an unsafe deletion. **Default to Defer-protect** for public APIs, exported
symbols, extension points and plugin seams, migration/compatibility paths, and
generated/vendored code — these stay even when they look locally unused, unless removal is
explicitly in scope and externally confirmed. When evidence is weak, prefer Defer-protect
over Delete now.

## Common Patterns To Inspect

- Code after unconditional terminators
- `if False`, `while False`, impossible enum/literal branches, duplicate `case` or `elif` checks
- Feature flags permanently disabled, removed, or never configured true
- Fallback providers after a resolver that always returns or raises
- Handler maps containing keys never used by router/event names
- Strategies registered but never selected by config or request values
- Old adapters behind a migration selector that no longer selects them
- Test fixtures or mocks that are the only callers of production functions
- Public exports that are not used internally but may be external API
- Framework callbacks invoked by decorators, naming conventions, reflection, serialization, dependency injection, or plugin loading

## Tool Notes

- `rg` proves textual presence or absence, not semantic reachability.
- Unused-symbol tools are conservative or heuristic; dynamic dispatch creates false positives and string-based calls create false negatives.
- Branch coverage can reveal missing runtime paths even when statement coverage appears complete.
- Type-checker unreachable warnings are strong evidence for impossible branches but depend on annotation quality and configured strictness.
- Do not treat low coverage alone as dead code; classify it as unexercised until entrypoints and runtime conditions are analyzed.

## Completion Criteria

The task is complete when the response distinguishes confirmed dead code from suspects, explains referenced-but-unreachable paths, identifies intentional/oxbow code, and gives concrete next actions with suggested validation. State which checks actually ran and their results. If code was removed, required checks must have been run or the reason they could not run must be stated.
