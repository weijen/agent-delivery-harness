# Failure-Mode Taxonomy

If you are recording a failed review, use a **failure class**, not one of
the eight modes below. If you are explaining why delivery left the expected
path, you can also suggest a **mode** on the deviation. The two fields serve
different readers.

## The Contract Freezes The Vocabulary

Use this page for meanings and
[trace-schema.v1.json](../schemas/trace-schema.v1.json) for exact spellings
and membership. The schema takes precedence. Adding, renaming or removing
a `failure_modes` value requires a contract change.

## Purpose

A `deviation` span identifies a departure from the workflow. Its
`harness.summary` describes what happened. A mode lets a maintainer group
similar cases across issues without searching for identical wording.
For example, several `flaky-environment` records might warrant checking
tool versions. The count alone does not establish a cause.

## The Eight Modes

### missing-context

The agent lacked information it needed and either guessed or stalled: an
instruction file it was never routed, a decision recorded only in an untracked
local artifact, a contract it did not know existed. The trace signal is a
deviation or failed span whose summary shows the agent discovering late what
it should have been handed up front. Distinct from `weak-sensor`: here the
information existed but never reached the agent; there the check itself was
too weak to produce the information.

### brittle-tool-interface

A tool or script interface invited misuse: ambiguous flags, silently
destructive defaults, output that parses two ways, an interface that behaves
differently in edge conditions than its help text implies. The trace signal is
a tool span sequence where a reasonable invocation produced a surprising state
that a later span had to repair. When an agent misused a *correct* interface
because of who it was acting as, prefer `role-violation`.

### weak-sensor

A test or gate passed while the behavior it guards was broken, or failed for
reasons unrelated to what it claims to check — the sensor exists but does not
bite. This workstream's recurring SC2015 shellcheck reds are partly this mode:
the local pre-push check was weaker than CI's, so "lint clean" locally was a
sensor that did not actually predict a green pipeline. The trace signal is a
green handback followed by a red CI or review verdict on the same feature.

### token-thrash

The run burned model tokens without converging: repeated re-reads of the same
files, retry loops on the same failing command, oversized context assembled
for a small question. The trace signal is in `gen_ai.usage.*` aggregates —
token or span counts far above comparable features — and in tool-span
sequences that revisit the same targets without new outcomes.

### premature-termination

The harness or an agent tore down state or declared completion while work was
still pending. The anchor example is issue #95's worktree teardown on red CI:
the finish path removed the worktree while the pipeline was still red, and the
finish-time trace span only survived because trace-lib pins the trace file to
the main-checkout root. The trace signal is a `finish` (or teardown-adjacent)
span that precedes, or coexists with, unresolved failure evidence.

### permission-friction

Progress stalled on sandboxing, credentials, or approval prompts: a command
that needed an interactive grant mid-run, a token scope too narrow for a `gh`
call, repeated permission prompts fragmenting one logical operation into many
retries. The trace signal is clusters of failed or repeated tool spans around
the same privileged operation.

### flaky-environment

The same inputs produced different outcomes across environments or runs — the
failure is in the substrate, not the change. The anchor example is this
workstream's SC2015 CI-vs-local shellcheck divergence: scripts that passed
shellcheck locally went red in CI twice, because the CI shellcheck version and
severity settings diverged from the local ones. (The same incidents also
exposed a `weak-sensor`; one incident may legitimately carry evidence for a
follow-up under either mode — the human review picks the dominant one, since a
span carries a single `harness.failure_mode`.) The trace signal is
identical-looking spans with divergent outcomes across runs or hosts.

### role-violation

An agent acted outside its role contract: writing when scoped read-only,
mutating shared state that belongs to another role, bypassing a gate it was
supposed to stop at. The anchor example is the reviewer checkout that detached
HEAD (issue #92's deviation): a review step performed a `git checkout` in the
shared checkout, leaving the workspace on a detached HEAD that a later step
had to diagnose and repair. The trace signal is a tool or agent span whose
actor/operation pair contradicts the role doctrine in
`harness.instructions.md`.

## Attaching A Mode To A Trace

When recording a `deviation` with `scripts/log-handback.sh`, set
`TRACE_FAILURE_MODE` only if the evidence supports a mode. The writer
stores a valid value in `harness.failure_mode`. For an unknown mode it
warns and omits the field. Existing traces without it remain valid.

If a stored span contains an invalid mode, `scripts/check-trace-consistency.sh`
reports `failure_mode_violation`. This differs from the writer's warning:
the bad value is already in the trace.

## Two vocabularies: failure *modes* vs failure *classes*

| Field | When to use it | If the value is invalid |
| --- | --- | --- |
| `TRACE_FAILURE_MODE` | Optional grouping for a deviation. Choose from `failure_modes`. | The writer warns and omits the mode. |
| `TRACE_FAILURE_CLASS` | Required for failed review verdicts and for consistency on failed or blocked conductor deviations. Choose from `failure_classes`. | The writer rejects the record. |

For example, `weak-sensor` is a mode; `missing-coverage` is a class.
Do not substitute one for the other or infer a class from a mode alone.
For class `other`, supply `TRACE_FAILURE_CLASS_DETAIL`. Follow the
[review handback rules](observability-and-trace-schema.md#review-handback-records)
for findings and the [escalation rules](HARNESS.md#repeated-failure-and-bounded-research)
for repeated deviations.

## Governance

An agent or a human may propose a mode. A human reviews the grouping,
investigates the cause and decides whether the harness should change.

### Non-Goals

- **No automated harness mutation.** No script, agent, or eval may modify
  harness scripts, instructions, or contracts because failure-mode counts
  crossed a threshold.
- **No auto-promotion.** A recurring failure mode does not automatically
  become a rule, a gate, or a contract change.
- Any proposed harness change arising from taxonomy evidence is a **normal
  GitHub issue**, citing the relevant traces and mode counts as evidence, and
  travels the same plan → implement → review path as every other issue.
