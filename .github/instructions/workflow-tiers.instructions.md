---
description: 'Task routing and impact-based classification; read when choosing a workflow. Host lifecycle gates remain mandatory.'
---

# Workflow Routing

Choose by the requested outcome, not file count or keywords.

| Task | Path |
| --- | --- |
| Question, explanation or read-only review | Answer directly; no issue, plan, worktree or implementation pipeline |
| Issue delivery in a harness-enabled project | Read [the canonical lifecycle](harness.instructions.md); it owns all delivery gates and proportionality |
| Proposed split or child issue | Read [parent and child issues](../../docs/parent-issues.md); each child still follows the canonical lifecycle |
| Explicit maintenance audit | Read the requested skill and respect its edit/report policy; an audit does not authorise publication or unrelated fixes |
| Other work in a project without an issue lifecycle | Follow the project's conventions and classify impact below |

This file owns the classification rubric. The host repository owns the delivery
lifecycle and authorization rules; in this harness, follow
[harness.instructions.md](harness.instructions.md). Tiers vary planning depth and
review output, not mandatory gate eligibility or the authorized endpoint.
Issue delivery continues sequentially through verified closeout under
[Session scope](harness.instructions.md#1-session-scope), unless the user
explicitly narrows or pauses it or a genuine block prevents safe progress.
Feature boundaries and context resumption require no routine reauthorization.

## Workflow Tiers

Route clearly read-only work to Tier 0 and clearly low-risk corrections to
Tier 1. For other changes, investigate and plan proportionately before deciding
Tier 2 or Tier 3 from the planned impact; an initial Tier 2/3 guess is not required.
Known risks and authorization limits apply during investigation, not only after
classification. If a Tier 1 task reveals material risk, reassess before proceeding.

An explanation is Tier 0; a local spelling correction can be Tier 1. A one-line
change to an approval control is not Tier 1 merely because the edit is small.
If the spelling correction turns out to alter executable configuration,
reassess its effects before continuing. Use applicable host configuration or
deployment skills without treating the task name as its risk classification.

### Tier 0 — Direct answers

Questions, explanations, status checks and reading logs with no intended state
change. Respond directly without planning or issue ceremony. Terminal use alone
does not make work read-only: a destructive command is not Tier 0.

### Tier 1 — Fast path

Local, reversible corrections with understood behavior that preserve existing
contracts and operating boundaries, with no new material trust, data-loss or
external-side-effect risk. Use a brief approach and applicable targeted checks;
follow the host lifecycle for review and delivery.

### Tier 2 — Lightweight structured

Bounded behavioral development within the existing architecture, with known
affected consumers that can be updated and verified together, and no material
Tier 3 impact. Updating an internal parser and its repository-owned callers can
qualify even when their internal interface changes.

### Tier 3 — Consequential boundaries

Material changes to trust or security controls (including authentication,
authorization, data isolation and approval controls), data-loss exposure,
irreversible external effects, consequential breaking contracts for independent
consumers, or architectural transitions requiring coordinated system changes.
Use deeper planning and risk-relevant safeguards for the actual impact.

Using an existing security mechanism is not the same as changing its policy.
Changing an independently consumed contract is not the same as updating known
internal callers together. Describing a possible deployment in a document is
not itself a deployment; actual provisioning, activation or teardown must be
assessed for its effects and authorization.

File/module count, internal interface changes, phased implementation, unfamiliarity
and planning depth alone do not establish Tier 3. Honor a request for deeper
planning without automatically changing the risk classification. Uncertainty
directs investigation; consequences determine safeguards. Investigate credible
critical risk before treating a change as contained. An agent capability limit
is a separate blocker, not a higher task-risk tier.

## Assess parallel work

Before implementation, record **serial** or **parallel** and why in the existing
plan or progress notes for every issue. For one indivisible task, a short reason
is enough: “Serial: one correction to one form.”

Compare possible child scopes in pairs. Identify actual prerequisites, files
both would edit and interfaces one must settle before the other can use them.
Priority alone is not a dependency. Reserve an exclusive window for a timed
benchmark. Compare the elapsed time that overlap could save with the extra time
for worker setup, resource contention, repeated validation, review and CI.
Count only meaningful savings after these costs as net savings.

Use the first matching schedule for each pair. Apply the last row to the whole
issue regardless of schedule. “Alone” means no competing work during that step.

| Condition | Schedule | Next step |
| --- | --- | --- |
| indivisible | serial | keep issue |
| exclusive resource | alone | keep issue |
| prerequisite | serial | keep issue |
| same file | serial | keep issue |
| changing interface | serial | keep issue |
| no net savings | serial | keep issue |
| net savings | parallel | propose and await owner approval |
| 6–10 features | retain schedule | continue; record why this remains one reviewable issue |
| > 10 features | retain schedule | stop before implementation; propose a split for owner decision |

Give the serial order, with prerequisites first, or propose useful child scopes
and specify which can overlap and when. Count features, not repair findings.
One to five features continue; six to ten continue with a recorded reviewability
rationale. Above ten features, [stop before
implementation](harness.instructions.md#3-deliver-the-issue-one-agent-one-context--352)
and propose a split even for serial work; the owner may retain one issue.
At any size, propose a split when risk or reviewability requires it. For **any** split, wait for
[owner approval](../../docs/parent-issues.md#plan) before creating children or
starting workers. Planning never starts Fleet.

## Conclude planning with the classification

Inspect enough relevant consumers, controls and effects to choose the smallest
correct approach. Planning may be a few sentences; do not require a separate
document or exhaustive investigation just to select a tier.

Before implementation, state the tier and its impact-based reason in the
existing progress or conversation, together with any missing preparation. For
example: "Tier 2: all affected consumers are internal and updated and verified
together; no trust boundary or independent contract changes."

If a provisional assessment changes, explain what evidence changed it. A
Tier 2-to-3 upgrade extends only the missing preparation before implementation.
A Tier 3-to-2 downgrade requires evidence ruling out the suspected Tier 3 impact;
reuse the existing plan and valid evidence. Unchanged classifications need no
duplicate plan or repeated justification. This concludes planning, not a new
gate or routine approval pause.

If credible critical risk remains unresolved, do not claim Tier 2 containment.
Investigate further or stop before the affected boundary when a safe approach
cannot be established. A higher tier does not resolve a capability limitation
or grant missing authorization. Reassess whenever implementation reveals a
material scope or risk change, before crossing the newly affected boundary.

## Delivery follows the host lifecycle

Choose the approach before decomposing features, following
[the breakdown flow](../../docs/HARNESS.md#the-breakdown-flow-plan--clarify--feature_list).
Apply [Authorization](harness.instructions.md#authorization) before chat-driven
edits and [Risk-proportionate delivery](harness.instructions.md#risk-proportionate-delivery)
for planning/review depth. The lifecycle owns the delivery sequence and gates;
classification neither expands authority nor waives them.
