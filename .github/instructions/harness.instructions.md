---
description: 'Canonical lifecycle for starting, resuming, delivering and closing harness issues. Read before issue delivery, not for read-only questions.'
---

# Harness Doctrine

Read this file for issue delivery. Questions and read-only reviews do not enter
this lifecycle. For active issue work, these rules take precedence over generic
workflow defaults; scale planning and review detail using **Risk-proportionate
delivery** below without dropping gates. The human-readable overview and diagram
live in [docs/HARNESS.md](../../docs/HARNESS.md).

If you deviate from the harness path: stop, report, recover — record the deviation with `scripts/log-handback.sh` (step `deviation`, outcome `blocked` — see the agent-span
conventions in §3) so the agent span and the Action Log entry are written together, then recover by returning to the
required lifecycle step before continuing.

## 0. Project shape (read this once)

Each repository links its product contract from `AGENTS.md`. Keep project milestones and
external commitments in its docs or issues. Scope each issue to one testable, mergeable deliverable.

## 1. Session scope

An authorized issue runs through **verified closeout** (§3). Complete features and repairs
sequentially: verify, protect outgoing content, commit and push, update progress, then
select the next item without a permission pause. If all items pass, proceed to review.
Pending CI means wait. Diagnose recoverable failures within escalation limits; never
bypass gates or fabricate completion.

The latest explicit planning-only, review-only, one-feature-only, pause or cancellation
request governs, even after resumption. Stop for genuine safety, authority or escalation
blocks; authorization for one issue does not extend to another. An approved plan for a
[parent issue](../../docs/parent-issues.md) covers the children in that plan.

### Authorization

For chat-driven coding, obtain approval to create a drafted issue unless that
authority is already explicit. If declined, do not implement inline. Read-only
work and explicitly waived personal scratchpad work are exempt. An existing
approved issue needs no repeat handshake.

Once authorized, resolve ordinary open questions in this order:

1. Read the issue, its comments and the project's guidance, contracts and code.
2. Apply the project's primary human user or expert role, then use your
   knowledge of that domain. Read the role from one line in the project's
   `AGENTS.md`; if it is absent, derive it from the repository and state it in
   the plan.
3. If project evidence and domain knowledge do not resolve the question, search
   public sources for relevant standards or common practice. Use generic search
   terms; never include client names, private project names or confidential
   details.

Make ordinary, reversible choices within the authorized scope. Record each
decision in an issue comment with the decision, reason, source and other options.
List decisions in the final summary, most important first.

Ask the owner before acting if a question remains unresolved or depends on the
owner's organization's rules, limits or approvals; security, permissions or
private data; cost; or an action that is hard to undo. Never invent an answer
for these cases. Do not ask the owner about small repairs to unpublished work,
including a replacement commit message for an unpushed commit.

Work autonomously within the authorized scope through the agreed endpoint.
Classification does not expand authority or waive security, privacy, publication
or merge controls.

## 2. Start-of-session ritual (always)

After any context compaction, re-read this section before any other action.
Preserve the authorized delivery objective and any explicit narrower endpoint
across compaction or resumption; neither is a new authorization boundary.
Use the upstream [Post-compaction re-anchor](https://github.com/weijen/agent-delivery-harness/blob/main/AGENTS.md#post-compaction-re-anchor)
and recover the actual candidate, evidence and next step. Compaction alone is not a
`deviation`: record one only when you acted before this re-read or missed a lifecycle
step. Put routine recovery notes, approvals and progress in `progress.md`.
Use [Agent-span conventions](#agent-span-conventions) for verdict fields and
[Same-Class Escalation](#same-class-escalation) for failed/blocked deviations.
Before each authenticated `gh` or `git` command, use the identity-activation
command in `AGENTS.md`; never run `gh auth switch`.

1. Start from the main checkout with `./scripts/start-issue.sh <N>`. It runs preflight,
   creates `feature/issue-NN-<slug>` and `.worktrees/issue-NN`, and prints where to work.
   Never implement on main. To resume, enter the existing worktree and run `./scripts/init.sh`.
   Set `REQUIRE_AZ=1` for cloud/infrastructure/deployment. GitHub auth is required;
   Azure auth is otherwise optional, signing warns, and detected project gates apply.
   Resolve hard preflight failures first.
   For a child issue, set `HARNESS_BASE_BRANCH=<parent-branch>` on this command;
   later steps then use that branch instead of `main`, and you close the issue yourself
   after merge ([child issues](../../docs/HARNESS.md#child-issues)).
2. Read **both description and comments**: `gh issue view <N> --json title,body,comments`.
   GitHub owns requirements; do not create local issue drafts. Read project contracts
   linked by `AGENTS.md`, the issue's progress and plan, and `git log --oneline -20`.
3. Confirm the baseline with the project's smoke check (`./scripts/init.sh` for docs-only).
   Select the highest-priority eligible `passes:false` item, or prepare for review if done.
   Put scratch in `.copilot-tracking/tmp/`, not the source tree or `/tmp`.

### Per-issue working directory (`.copilot-tracking/issues/issue-NN/`)

Keep human-readable local tracking here across sessions; never commit it. `feature_list.json`
owns criterion/sensor state. `progress.md` records changes, evidence, SHAs and next step;
the Action Log is rendered from spans. For non-trivial work keep the problem, approach,
decisions and verification plan in `plan.md` and update it at milestones.

## 3. Deliver the issue (one agent, one context — #352)

One delivering agent owns the issue in a continuous context. The only other model
invocation is independent review and any required repair review (gate 3).

Workflow per issue:

1. **Start (gate 1):** `./scripts/start-issue.sh <N>` from the main checkout — preflight,
   identity binding, branch + isolated worktree, tracking scaffold. Read the GitHub issue
   (description AND comments), then choose the minimum correct approach using
   [the breakdown flow](../../docs/HARNESS.md#the-breakdown-flow-plan--clarify--feature_list)
   before authoring a `feature_list.json` of criterion-sized
   features (one is sufficient for one genuine criterion; each mapped to executed regression assertions, plus runtime evidence when it
   crosses a real runtime boundary). Count genuine features, not repair items:
   1–5 features continue; 6–10 continue and record why this remains one reviewable
   issue. Above 10, **STOP before implementation** and propose a split; the owner
   may choose to retain one issue. At any size, propose a split when risk or
   reviewability warrants it. Include footprint analysis to distinguish serial
   work from genuinely parallel-safe work; never split without owner agreement.
   To deliver it as
   child issues, follow [parent and child issues](../../docs/parent-issues.md).
2. **Deliver features with TDD, one at a time.** Start with the smallest real path
   from input to the user's observable result, not complete defensive layers around
   each component. Write the failing test first; never weaken or
   delete a test to make it pass. Record any deviation as a `deviation` span at
   the moment it happens. Verify each feature with
   **scoped sensors** (gate 2): `./scripts/run-sensors.sh green --declared <sensors> --diff <feature-base-sha>`.
   Before the feature's first edit, capture `git rev-parse HEAD` in its local tracking;
   keep that base fixed across partial commits and repair greens. Do not replace
   it with a moving HEAD or keep inheriting completed features through origin/main.
   Never run the full suite mid-loop, including as recovery for shared changes or
   discovery errors: invalid selection stops visibly. Real whole-suite wrappers
   carry `# harness-sensor-stage: boundary` before their first shell statement and
   run at applicable issue gates/CI, not inside feature greens. Targeted e2e and miniature
   hermetic runner fixtures remain feature-eligible; an incompatible declaration
   is an error, never silently dropped coverage. Historical FULL-fallback evidence
   remains readable but is not permission to emit new feature-time full runs.
   These `green` and `--gate` forms are the only sensor
   execution shapes; their process exit is the gate result. Green summaries are
   **recorded by the runner itself** into the issue's `sensor-evidence.jsonl` (#441) —
   never hand-copy `SENSORS` lines into ledgers or notes; the reviewer validates the
   script-recorded rows with `scripts/validation/verify-sensor-evidence.sh <NN> --head <recorded-sha>
   --mode green` and matches the scoped command/log to that feature's tested changes.
   Apply [Publication exposure protection](#publication-exposure-protection)
   before each feature commit/push, including repairs.
   Feature greens run before their commit, so their recorded SHA is not a claim
   that the final reviewed HEAD already passed its applicable gate. Only after approval,
   use `--head <final-sha> --mode pre-pr` for final applicable evidence. A direct
   `bash tests/.../test_*.sh` multi-glob invocation is a deviation because Bash
   executes only the first match.
   Once green, mark the actual feature `passes:true` and update progress with
   changes, evidence, commit SHA and next item; update the plan if it changed.
   Commit and push each completed feature. A verification-only feature with no
   tracked diff needs no empty commit; record its result in local tracking.
   Immediately select the next required feature if items remain; otherwise
   proceed to review. Stop here only for an explicit narrower endpoint or a
   genuine block under §1, not because a feature ended.
3. **Independent review (gate 3), once, pre-PR:** first run
   `./scripts/create-pr.sh --prepare` to synchronize before final verification,
   then invoke the `code-review-subagent` for the initial independent review in `concise` mode for contained low-risk work,
   or `full` mode for higher-risk work, over the whole branch diff
   with scoped feature evidence and appropriate cheap syntax/format/lint checks.
   Do not repeat preparation or review merely because `main` advances. If explicit
   synchronization changes an approved HEAD, preparation carries its approval only
   when Git proves its contribution unchanged. Keep the original verdicts and run
   fresh applicable validation. Changed or unproven contributions need scoped
   review of affected changes; absent prior approval requires initial review.
   Do not require or run a full suite before review. It issues
   per-feature verdicts (recorded as `review_verdict` spans with the #318 attribution contract).
   A `NEEDS_REVISION` verdict routes the feature back to you; repair it in this same context, and
   re-reviews are `repair`-mode and scoped to the revised features. Repair commits move HEAD,
   so the resulting candidate needs its own explicit final pre-PR validation.
   Scoped repairs may explicitly carry unaffected original verdicts under
   [Scoped repair currency](#scoped-repair-currency); never invent refreshed
   passing verdicts for unreviewed features.
   `./scripts/validation/review-gate.sh approve` records review approval only and never
   runs sensors. The retained `rebind-evidence.sh` compatibility helper only
   verifies existing rows; it cannot refresh missing, stale or invalid evidence.
   Same-class escalation (#317/#327) applies to your own repairs: on the second
   same-class failure reassess the approach before expanding the repair.
4. **Ship (gate 4):** compose `./scripts/init.sh` and
   `./scripts/run-sensors.sh --gate pre-pr` on the approved final HEAD under
   the [shared budget](#shared-test-execution-budget), then
   `./scripts/create-pr.sh` → CI → `./scripts/merge-pr.sh --squash --delete-branch` (authoritative MERGED + merge SHA,
   #328) → `./scripts/finish-issue.sh` (write-once conclusion #323 and teardown
   gated on live merge evidence #316). Publication verifies current-HEAD applicable
   pre-PR evidence; it neither executes sensors nor synchronizes the candidate.
   New local changes require new evidence. Later main changes rely on PR CI,
   without claiming that existing green checks cover every subsequent base update.
   If the final applicable gate fails, repair with scoped checks, obtain relevant
   re-review and approval, then rerun the final gate on the repaired candidate.
   One final gate describes the successful unchanged-candidate path, not a retry cap.
   Final selection includes routine checks and declared relevant-change
   obligations from the merge base with already available `origin/main`.
   Missing base or metadata discovery fails; callers cannot narrow pre-PR
   through `--diff` or declarations. This is not a remote-base freshness gate.
   `scope=applicable` describes the executed set honestly; it is not the old
   canonical full inventory. Explicit release and maintenance boundaries retain
   their groups through `--gate release` and `--gate maintenance`.

### Shared test execution budget

Apply the [shared budget contract](../../docs/HARNESS.md#shared-test-execution-budget):
one required run has 900 seconds of cumulative test wall time across profiles, sensors
and nested runners (parallel overlap counts once). 600 seconds is a target, not a cutoff.
For final local validation run
`./scripts/validation/validate.sh bash -euc './scripts/init.sh && ./scripts/run-sensors.sh --gate pre-pr'`.
CI, release, maintenance and explicit evaluation boundaries use the same budget.
Separate TDD iterations and local/remote runs are distinct sessions. Independent install,
build, format, lint and typecheck are excluded; preparation inside a test counts.
Exhaustion stops tests with bounded cleanup and a nonzero diagnostic, never successful
evidence. Do not reset, extend, split or disable the budget or narrow coverage to fit;
escalate a genuine conflict to the owner.

Verify every completion claim against actual tool output in this session. A count of
passing sensors requires the matching HEAD-bound `SENSORS ... ran=N failed=0` and
runner-written `sensor-evidence.jsonl` row; intentions or hand-copied output do not count.

### Risk-proportionate delivery

Use the [workflow tiers](workflow-tiers.instructions.md). Route clear read-only and low-risk
work directly. Otherwise investigate before classifying; before implementation record the
tier, impact-based reason and missing preparation in progress or conversation. For contained
reversible work, a short approach and `concise` review suffice. Use a fuller plan and `full`
review for material risk or consequential unresolved contracts. Neither changes gate eligibility.
Honor deeper planning without equating complexity or unfamiliarity with risk. Preserve valid
evidence; reassess before crossing a newly affected boundary, extending only missing preparation.
Do not treat unresolved credible critical risk as contained. Ask only for consequential
decisions, not a routine approval. No additional tier file or gate engine.

**Review profile at issue completion.** At issue completion (all features `passes:true`), the single end-of-issue review
runs under [Review acceptance policy](#review-acceptance-policy), returning the
four per-feature verdicts defined by the fresh-context reviewer.
Three failed review rounds for the same unrepaired defect (same reviewed SHA or an explicit
`repeat_of` chain) trip `review_reject_cap_exceeded`; three distinct repaired findings warn, while
five total countable failures from at least two rounds remain the hard moving-goalposts backstop.
A round is one `TRACE_REVIEW_EVENT_ID` at one reviewed SHA, so one review never trips the cap however
many findings it has. A failure without an event ID is its own round; if any failure lacks a reviewed
SHA, three failures trip it. A cap asks the human for
a **design ruling**, not a fourth point repair; `review-gate.sh` remains its deterministic enforcer.

For multiple required findings, follow [review and recovery](../../docs/HARNESS.md#review-and-recovery): one repair item per finding, scoped green per item, one batch-end repair review. Optional observations are not required repairs.

### Review acceptance policy

This is the authority for review modes, audit applicability and finding
dispositions. Other maps, skills and reviewer guidance reference this policy.

- `concise` suits contained low-risk work; `full` suits higher-risk work.
  Both perform the same four-verdict finding pass, adversarial test judgment
  and independent whole-diff `public-exposure-audit` before PR publication.
  Output length changes, not approval obligations.
- `repair` reviews only named revised/affected features with all four verdicts
  and targeted regression judgment. Use explicit unaffected-verdict carry under
  [Scoped repair currency](#scoped-repair-currency), not wider verdict restamping.
  New repair content still needs exposure protection before publication.
- `security-audit` applies when the change affects authentication/authorization
  or approval controls, CI/workflows, provisioning or data movement. It is not
  mandatory for unrelated prose. The independent review includes the applicable
  audit judgment without adding another delivering agent or review topology.
- The five owner-requested quality audits (`find-duplicates`, `find-over-design`,
  `find-brute-force`, `dead-code-detection`, `sync-docs`) do not run automatically
  per PR; ordinary code-quality judgment remains part of review.

Reviewer and audit reports use the same disposition meanings:

| Severity | Meaning and disposition |
| --- | --- |
| BLOCKING | Supported unmet spec, required verification, safety/exposure or lifecycle obligation; remediate before approval. |
| CRITICAL | Supported material severe bug, vulnerability or data-loss risk; remediate before approval. |
| MAJOR | Supported significant in-scope quality defect; remediate before approval. |
| MINOR | Optional improvement; does not block approval or create repair work unless accepted into scope. |

A blocking finding needs an executed reproduction **or sufficient static
evidence** proving the defect and its material consequence. Never demand unsafe
execution when static evidence suffices. Failure to reproduce or inability to
execute safely is an unresolved suspicion, not automatically a MAJOR: report
the uncertainty as advisory with a proposed verification, without blocking
approval or writing a remediation item solely for that suspicion.

Report confidence separately from severity. Pattern matches, scanner labels
and checker warnings are clues, not proof. Intentional public/synthetic content
is Accept, not exposure. Apply the issue's required obligations; do not make
optional polish mandatory. `APPROVED` requires all four verdicts to pass with no
supported BLOCKING/CRITICAL/MAJOR remaining; otherwise return `NEEDS_REVISION`.
Remediate supported defects and verify repairs before approval. Unresolved
scope/authority decisions go to the owner, not to a fabricated implementation
repair. Optional observations need no debt entry merely to permit completion.

### Blocked-review recovery

At blocked review, **repair is the default**. Only an explicit human request at this point opens [the required replanning procedure](../../docs/HARNESS.md#human-requested-replanning-at-blocked-review). Preserve traceability, unaffected evidence and truthful completion; only the owner may change requirements. Replanning does not grant approval.

### Publication exposure protection

The delivering agent inspects staged content before committing and **all
outgoing commits, content and relevant Git metadata before every push**,
including feature and repair pushes. Compare with the destination branch's
known remote tip (or the known base for a new branch); inspect the outgoing
range, not only its final tree. A secret added then deleted is still in history.
Check author/committer metadata and any outgoing tags or other refs too.
Classify real secrets/private material versus intentional public/synthetic
content using `public-exposure-audit`; do not commit or push prohibited material.
If the outgoing range or destination is uncertain, resolve it before pushing.

This focused protection is the delivering agent's responsibility, not another
full independent review for each feature. The independent whole-issue review
still performs the whole-diff exposure sweep before PR publication. Any content
added after that sweep needs the same protection before its own publication,
including repair content and PR text. Repeat inspection when outgoing content
changes. Already-published exposure requires an explicit owner response, not
silent history rewriting. A later pre-PR audit cannot retroactively protect
earlier pushes.

#### Required per-feature handoff sequence

Follow §3. `feature_start` is not required for `passes:true`; historical
completed features remain valid without a start span.

#### Agent-span conventions

Only the delivering agent writes deviations and verdicts with `scripts/log-handback.sh`.
For a failed or blocked deviation, follow [Same-Class Escalation](#same-class-escalation)
for the class, disposition and any research provenance; no reviewer SHA is needed.
For a verdict, verify HEAD still equals the independently reviewed SHA and use
[Review handback records](../../docs/observability-and-trace-schema.md#review-handback-records).
Record one fail per finding; never aggregate or invent verdicts.

### Scoped repair currency

For any repair verdict or carry, apply [Scoped repair currency](../../docs/HARNESS.md#scoped-repair-currency). Review all intervening impacts; carry an unaffected original verdict only with its SHA and explicit rationale at this candidate. Never restamp it. The [review gate](../../docs/HARNESS.md#review-gate) distinguishes hard obligations from warning-only trace diagnostics.

## Same-Class Escalation

On failure select the schema class and disposition. At the second same-class failure reassess the approach instead of repeating point fixes. Follow [Repeated failure and bounded research](../../docs/HARNESS.md#repeated-failure-and-bounded-research) for routing, recorded fields, research limits and provenance. Stop at an applicable escalation cap.

## Durable Class Lessons

Prefer a regression test for a repaired defect. A permanent instruction is optional,
only for recurring, generalizable knowledge not adequately expressed by code or tools.
Do not turn each local exception into a rule for every future task. If needed, replace
superseded guidance with one or two lines in `AGENTS.md` or an existing, non-symlinked
`.github/instructions/*.instructions.md` file. Optional `TRACE_DURABLE_RULE_PATH` /
`TRACE_DURABLE_RULE_SUMMARY` remain a validated pair; omit both when no lesson is needed.

## 4. Sensors — run to self-correct (quality-left)

§3 owns execution order. Feature evidence uses declared plus affected sensors
from the fixed base; final applicable evidence covers the approved HEAD.
Run cheap applicable format/lint/type checks too: Python source activates the
shared profile, and harness shell changes require shellcheck. Do not commit
on red or repeat adequate checks without changed content, failure or a concrete
gap. [Review acceptance policy](#review-acceptance-policy) owns inferential checks;
§6 explains publication and CI enforcement.

### Completion sensors: regression vs. end-to-end

`passes:true` means the feature is protected against regression and, when applicable, proven
runnable through the real boundary.

- **Regression sensor starts immediately.** Every feature needs a deterministic test or gate
  that would fail if the completed behaviour regresses (unit test, contract test,
  architecture-fitness test, golden fixture/checksum, local gate, or — for prompt/analyzer
  assets — a snapshot test of expected structured output on fixed test input).
- **End-to-end starts when there is a runnable boundary.** Once a feature exposes an
  external-service call, an agent loop, a CLI report, or a deployed endpoint, its feature-completion sensor
  must exercise that boundary as a user/system would. Do not mark it `passes:true` on unit
  tests or API-shape checks alone.
- **Write sensors into `feature_list.json`.** Prefer simple per-feature string fields:
  `regression_sensor` for the deterministic check and `e2e_sensor` for the runtime smoke
  (use `null` when no runtime boundary exists yet).
- **Reuse sufficient evidence.** One executed behavioral test may satisfy both regression
  and E2E obligations if it genuinely exercises the required real runtime boundary.
  Mocked unit-only coverage cannot replace that boundary. Different criteria may
  name the same existing sensor and identify their relevant assertions.
- **Issue landmarks.** Issues that mechanise project milestones inherit the relevant exit
  criteria from the GitHub issue and project docs. The project validation plan is the
  authoritative source for what "runnable" means at each phase.

### What counts as one feature

A feature is one externally observable acceptance criterion, not a unique test file
or command. Split unrelated concerns, not shared test machinery. Each criterion
must map to concrete executed evidence; shared sensors do not force criteria to
merge or require duplicate cases.

### Minimum working path

Work backward from the user's acceptance result. Identify the necessary inputs,
transformations and output, and prove one real path through them before expanding
the implementation. For existing code, first check that the intended path actually
uses the completed components; merged components alone do not prove integration.
Use TDD for this vertical slice, then add the next required behavior.

At an unexpected failure, distinguish a necessary product constraint from a problem
introduced by the chosen approach. Consider eliminating the unnecessary step before
adding retries, pagination, configuration, recovery or another abstraction around it.
Do not anticipate future tests or defend impossible internal states.

Keep authorization, secret protection, irreversible-data-loss prevention and required
runtime evidence from the start. A working slice is not permission for unsafe
publication. Stop when the requested result and necessary failure protection are
proven; stronger robustness, generic flexibility and more tests are not goals.

### Minimum sufficient verification

Behavior changes still require RED, minimal implementation to GREEN and safe
refactoring; existing tests may provide RED. No-new-test outcomes do not waive TDD,
and non-behavioral edits do not require invented tests. Keep exactly one independent
case per required observable behavior in the same failure scenario within a suite.
Distinct necessary scenarios remain distinct, and repeated TDD/local/CI execution
is not another case definition. Before consolidation or retirement, identify the
retained assertion detecting the required behavior/failure; runtime savings alone
are not justification.

The existing independent review assesses missing and redundant coverage together.
Require new tests only for an explicit criterion or a credible in-scope failure
that existing assertions cannot detect. Stop when adequate evidence proves those
obligations: speculative cases, exhaustive combinations and stronger rubric scores
are not default merge requirements. Preserve necessary negative, security/data-loss
and real-runtime evidence. Resolve genuine coverage/budget conflicts with a human
scope/design ruling, never automatic deletion, weaker assertions or narrower selection.
This replaces contradictory verification demands; it adds no review stage, case
quota or per-green proof bookkeeping.

## 5. End-of-session ritual (leave a clean state)

Normal completion leaves a clean, verified state with no debug leftovers or
unfinished required work. A genuine block or explicit pause instead requires
truthful tracking and safe preservation of work, not fabricated green gates.

> **Dates: never guess.** Any date you write into a doc (status doc "Last updated", a
> `tech-debt-tracker.md` row, a log entry) must come from the real clock — run
> `date '+%Y-%m-%d'` and use its output. An LLM has no reliable sense of "today"; treat the
> shell (or the `git log` author dates you can already see) as the source of truth, exactly as
> you would for any other fact. Do not write a remembered or estimated date.

Use §3's verified issue closeout as the normal endpoint, not a second procedure.
At an explicit narrower endpoint or genuine block, record the actual state,
remaining work and reason; never label unfinished work complete or force a
passing state. Keep local tracking accurate, preserve the script-rendered Action
Log and remove scratch/debug leftovers from tracked changes. An interrupted
session preserves the same authorized objective for resumption.

## 6. Branching & commits

- One branch per issue: `feature/issue-NN-<slug>`, created together with its worktree by
  `./scripts/start-issue.sh <N>` (§2). Develop in `.worktrees/issue-NN`, not the
  main checkout. After the PR merges, run `./scripts/finish-issue.sh <N>` (optionally
  `DELETE_BRANCH=1`) from the main checkout to remove the worktree and prune.

### Pre-PR verify gate (MANDATORY — stop here before `gh pr create`)

Follow §3's single ordered procedure. Preparation fetches/synchronizes without
sensors, publication or a new publication round; default rebase can be replaced
by `CREATE_PR_NO_REWRITE=1` merge. Approval runs no sensors. Publication does not
synchronize or run tests: it verifies current approval and nonempty applicable
evidence for the clean current HEAD, pushes exactly that commit and opens the PR.
Do not replace `create-pr.sh` with raw `gh pr create`. Changes to the candidate
require corresponding review and validation again. Dormant toolchain metadata
alone does not activate Python product gates.

**Project CI:** preflight signatures are advisory. Before publication `ci-gate` validates
the [project-owned check declarations](../../docs/HARNESS.md#project-ci-coverage-gate);
`SKIP_CI_GATE=1` skips this check only, never candidate-bound evidence at merge.

### Publication and merge enforcement

Later main updates rely on remote PR CI; local evidence does not guarantee
freshness after every base update. Do not stop at "PR ready" when closeout is
authorized. `merge-pr.sh` requires green checks, including completed harness CI
for the PR head, and confirms authoritative MERGED state and merge SHA.
Use an explicit method (`--squash --delete-branch` in §3); a bare invocation can
fail even with green CI and trigger G3 below. Never bypass it with raw
`gh pr merge`. GitHub auto-merge stays disabled; admins should also require
harness CI in main's branch protection.
- **Diagnose red CI before rerunning it.** Reproduce it on the image and tool
  versions in the failed job's log, not only locally ([platform parity](../../docs/HARNESS.md#platform-parity-and-verification-authority)).
  A green rerun is not a diagnosis. If the cause stays unknown, tell the owner
  before merging.
- **Post-PR termination guardrails (#450).** Post-PR progress cannot be proven — CI is
  non-monotonic (a real run went red→green→red) — so the loop is **budgeted**, never open-ended.
  Three guardrails enforce it; each release is a **human design ruling**, never
  a fourth automated repair:
  - **G1 round budget** — `create-pr.sh` refuses at `POST_PR_ROUND_CAP` (default 3) prior
    `pr_create` rounds, printing the per-round fact table from the trace. Release:
    `RELEASE_POST_PR_ROUNDS=1`.
  - **G2 structural-red** — `merge-pr.sh` records failing checks per head; the same check red at
    ≥ 2 distinct commits requires investigation beyond another branch point-fix
    (base workflow, environment or self-test blind spot). Exit 3 +
    handback. Release: `RELEASE_STRUCTURAL_CI=1`.
  - **G3 green-freeze** — a merge failure with green checks (protection, missing approval,
    conflict) writes a freeze marker; `create-pr.sh` refuses further rounds — every commit after
    green has only downside. A successful merge clears all guardrail state. Release:
    `RELEASE_GREEN_FREEZE=1`.
- **Merge covenant (#460).** Never merge with raw `gh pr merge` — every merge to `main` must
  carry provenance: the `pr_merge` span that `merge-pr.sh` writes. If an emergency genuinely
  requires an out-of-band merge (e.g. a CI bootstrap deadlock where the fix cannot green a CI it
  is itself repairing), record it FIRST: write a `log-handback.sh conductor deviation` span whose
  summary names the reason and at least the 12-character SHA prefix of the commit (retroactive
  records are allowed and clear the audit). The `merge_provenance_gap` trace rule reconciles
  `main` first-parent history against these records and surfaces every unreferenced merge as a
  counted warning on each review-gate round — bypass is permitted under necessity, silence about
  it is not.
- Conventional commits: `type(scope): summary` (≤ 50 chars) + bullet body. Don't reference
  internal workflow phases.
- **Never disable commit signing** to dodge a passphrase. If signing fails, stop and ask the
  human.
- On an SSH-signed repo, `git log %G?` may report `N` ("no signature") even when signing
  succeeded — that only means git lacks `gpg.ssh.allowedSignersFile` to *verify* locally. The
  authoritative local check is `git cat-file -p HEAD | grep -q 'BEGIN SSH SIGNATURE'`; for
  GitHub-side status use
  `gh api repos/<owner>/<repo>/commits/<sha> --jq .commit.verification.verified`. Do not
  conclude signing failed from `%G?` alone.
- Never force-push or amend already-pushed commits on a shared branch.

## 7. Invariants over implementations

Enforce boundaries centrally; allow autonomy locally (OpenAI lesson).

- Parse/validate structured outputs from external services at the boundary
  with typed models matching the canonical project schemas; never build on guessed shapes.
- Config/secrets come from env, never hard-coded. Service endpoints + keys live in `.env` /
  a secrets manager; never embed a live endpoint URL (e.g. a `<resource>.openai.azure.com` host)
  or `sk-...`-style key in source.
- Every generated artifact carries enough source identifiers and producer metadata to be
  traced back to its inputs and producing component.
- Customer-confidential material (raw media, decks, screenshots, exports, secrets) is never
  written to a tracked path; the `.gitignore` enforces common file patterns, but the rule is on
  you.

## 8. Garbage collection (fight entropy)

Agents replicate existing patterns, including bad ones — drift is inevitable. Pay debt down in
small increments, not painful bursts.

- The inferential drift skills do **not** run per PR. Adopters can invoke the installed
  audit skills on demand. Only the harness source checkout provides the owner-driven
  `scripts/maintenance/audit-sweep.sh` driver (`--dry-run` first, `--consolidate` for the roll-up);
  it is a manual maintainer tool, not part of either installed profile or a CI dependency.
- Record accepted in-scope work deliberately deferred with owner agreement in
  `docs/tech-debt-tracker.md` (create on first use).
  This tracker is project-owned state, not a populated reusable harness asset;
  installation must preserve an adopter's existing debt records.
- Keep `docs/` honest against the code: if a doc no longer reflects behaviour, fix it (or file
  debt). The project docs are the contract — if reality drifts from a documented requirement or
  architecture component, update the relevant doc in the same PR that introduced the drift.

## 9. The steering loop (for the human + agent)

Use [Same-Class Escalation](#same-class-escalation) to reassess recurring failures
and [Durable Class Lessons](#durable-class-lessons) for selective regression
protection or permanent guidance. Repetition does not automatically require
more instructions.
