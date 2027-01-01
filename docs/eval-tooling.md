---
title: Evaluation tooling
description: Maintainer reference for the implemented local evaluation commands and contracts
---

Use these tools to check a manifest or run a deterministic harness test
and inspect its [scorecard](#scorecard-contract). They cannot tell you
which skill an IDE selected, how well a model performed or what it cost.

Use the source checkout or a developer installation with the
[portable L0 assets](../scripts/install-harness.dev.assets). The default
adopter install omits these tools. This guide stays in the source repository.
For issue delivery, follow [HARNESS.md](HARNESS.md).

## Choose the least costly sufficient evidence

Start with the acceptance criteria, not the file extension. From the source
checkout, use `uv run python tests/evals/bin/evaluation.py plan link` for a
corrected link. Open the target and check the anchor. For `wording`, review
the meaning in context. Neither correction alone needs a model trial.

If you change how an agent handles broken links, use `plan behavior`.
Run the regression check and exercise the real runtime. Add
`--require-comparison` to **any** plan that requires live comparison.
This offline tool returns `blocked` and exits 1 in that case. Keep the
criterion open until you have valid, separately authorized live evidence.
`planned` lists work to do, not checks that passed. Record the checks you
ran, their results and any missing evidence in issue progress.

## Replay a controlled comparison offline

```bash
uv run --frozen python tests/evals/bin/evaluation.py compare \
  tests/evals/fixtures/skills/link-repair.json
```

The [synthetic pair](../tests/evals/fixtures/skills/link-repair.json) uses
one neutral task and two fresh copies of the same broken guide link.
The runner checks both setups before replay. It accepts only the built-in
offline model, fixture-only permissions, all three enabled tools and no
extra options. To try another repair, copy the pair and change the
`replace:` filename and reported result. Use a lowercase Markdown filename
without directories. The runner reads the file, edits it and checks the link.

`usable` means the reports agree with the observed outcomes, not that both
repairs worked. The example changes from `broken` to `fixed`. An invalid
report exits 1 with the error and completed attempts, not a comparison.
Each offline attempt costs zero. Save stdout locally, including failures.

For a separately required live trial, freeze the sanitized input, neutral
task, model version, tools, permissions and settings. Vary only the change
under test. Verify supported options and effective tool access for both
arms before spending. Keep the actual actions, independent outcome checks,
exit status and provider charges for every attempt, even failed ones.
Reject missing, contradictory or mismatched evidence. This replay does not
launch a provider or validate live reports.

## Check one operation against an approved cap

This local ledger does not grant spending authority or launch a model.
Use it only with an explicit cumulative cap and a verified provider ceiling
for the **entire next operation**, including any delegated work. A soft CLI
limit, estimate or unknown cost is not a ceiling. Stop if you cannot verify
the bound. Check the trial prerequisites first.

One coordinator initializes one private local database per authorization.
Start with known settled spend and no unrecorded commitments. Every worker,
subagent, retry and resumed session must use that same absolute path, not a
worktree copy. Do not reset it after a failure. Use a stable stream name for
sequential work and a unique attempt ID for each launch.

This offline example uses synthetic USD amounts. Run it from the source checkout.

```bash
ledger="$(mktemp -d)/budget.db"
budget() { uv run --frozen python tests/evals/bin/evaluation_budget.py "$ledger" "$@"; }
budget init 10 0.794175
budget reserve pair baseline-1 --provider-bound 7.86
budget settle baseline-1 1.345825 failed
budget reserve pair baseline-2 --provider-bound 7.86
budget status
```

Only a fresh `reserved` result with exit 0 permits one operation. The ledger
adds settled charges, all outstanding maxima and the next bound. It accepts
equality: the retry above commits exactly $10. It does not reserve a future
candidate. Any outstanding attempt blocks new reservations in every stream.
Settle each attempt once with the confirmed actual charge and
`completed` or `failed`. If the charge is unknown, leave the reservation open.
After interruption, check `status` and reconcile with the provider. Never
launch again from a saved receipt. A charge above its bound stays recorded
and blocks new reservations. Keep the ledger with the private trial records.

## Exercise Fleet recovery before a field pilot

Use a source checkout with the Python tools installed. This exercise runs
disposable processes, not live Copilot sessions. It does not update a board.
Keep the output local. Record `git rev-parse HEAD` and any uncommitted changes
with the results. Use one validation budget for the exercise.

```bash
PYTEST_ADDOPTS=--capture=tee-sys ./scripts/validation/validate.sh bash -euc '
  bash tests/scripts/fleet/test_fleet.sh
  bash tests/scripts/test_delivery_timing.sh
  bash tests/scripts/lifecycle/test_post_pr_guardrails.sh
  bash tests/scripts/validation/test_verdict_currency_gate.sh
'
```

Check the results for these ten scenarios:

| Scenario | Evidence to check |
| --- | --- |
| Reviewer exits while the worker lives | `reviewer-exit`: event, alert and local HTML update in Unix seconds. One alert; no new worker. |
| Worker crashes | `crash`: one confirmed resume in the same session. A second failure escalates. |
| Healthy 30-minute review | The observer and timing report agree on independent review, not idle time. |
| Legitimate 20-minute CI wait | The same controlled clock check attributes the interval to CI. |
| CI finishes without the coordinator | `green-ci` returns to merge verification. `no-verdict-ci` must stop. |
| Dependency finishes | `cleared` resumes. An unknown or positive blocker count stops recovery. |
| Repeated failed checks | The post-PR test escalates repeated failures across revisions. `rejected` preserves the stop. |
| Owner pauses or cancels | `pause`, `new-pause` and `cancel` do not restart work. |
| Coordinator restarts during review | `restart` retains one worker and retrieves the returned review. |
| GitHub is unavailable | `outage` escalates without a replacement. |

The launcher rows give the injected stop time, recorded action time, action,
next step and seconds from detection to confirmed resumption when applicable.
The trigger precedes the actual process exit, so the difference between the
two timestamps minus the recovery delay is an upper bound on detection time.
Require detection and visible local status within 60 seconds of the event
and recovery within 120 seconds of detection. The HTML check includes the
page reload interval. For a live display measurement, also open the fixture
page before the event and time the visible status row without manual reload.
Do not count a hidden chart title or a file timestamp as browser visibility.
Stop on duplicate work or a skipped gate. These trials are not field data.

## Compare delivery times offline

From the source checkout with the Python tools installed, try this synthetic
example. It measures 2.333 seconds of file editing in a 12-second window.
The remaining 9.667 seconds are **unknown**, not idle.

```bash
uv run --frozen --offline python tests/evals/bin/delivery_timing.py \
  --issue 42 --start 2026-03-15T14:00:00Z --finish 2026-03-15T14:00:12Z \
  --events tests/fixtures/copilot-log-review/cli-events-1.0.72-1.jsonl
```

Use `--cutoff` instead of `--finish` for an unfinished run. Include a time
zone. Use the same observation boundaries and input types for comparisons.
Keep inputs and stdout private. The [reporter](../tests/evals/bin/delivery_timing.py)
does not call services, save a report, or print prompts, paths or tool output.
It cannot verify that the files you select belong to the same run.

Supply only evidence for one issue. Each source reference gives the input
and line number, starting at 1.

| Option | What it measures |
| --- | --- |
| `--events FILE` (repeat per worker) | Native CLI JSONL, including Fleet `log.jsonl`. `worker1`, `worker2`, etc. follow argument order. Starts and terminals must match the same call within a session attempt. |
| `--trace FILE` | Issue [v1 trace](observability-and-trace-schema.md). Timed preflight, feature-list and review gates count as validation, not independent review. The timestamp marks the end, to the precision of the writer. |
| `--alerts FILE` | [Fleet](parent-issues.md#run-the-children-with-the-launcher) `events.log`. Reviewer failures and cancellations join by incident ID from session, call and start time. For `log.jsonl`, the adjacent `id` supplies the session if the log does not. A worker exit alert has no precise termination time. |
| `--ci-job FILE` | Local GitHub Actions job JSON for the initial candidate. The completed job's `started_at` and `completed_at` bound CI. `first_pass_ci` describes only this job: success or failure on `run_attempt: 1`, never a retry or the whole PR. |
| `--sensors FILE` (repeat per run) | [Sensor diagnostics](HARNESS.md#sensor-diagnostics) `sensors.tsv`. `unplaced_sensors` preserves elapsed milliseconds and exit codes separately. Without absolute timestamps these cannot establish wall time or window membership. |

To measure recovery, match an alert to the actual retry, not a plan to retry.
For example, `--recovery 669d29b3d7b3bff4=worker1:6` identifies the new
reviewer's `subagent.started` line, or `session.start` / `session.resume` for
a worker exit. Check that it resumes the same task. The report counts distinct
linked starts as recovery interventions. It reports termination to detection
and detection to recovery separately. These durations are not extra wall time.
For a matching `Paused or cancelled` alert, detection latency starts at the
reviewer abort or cancellation, not a later tool failure.
Only add `--avoidable 669d29b3d7b3bff4` if independent evidence confirms the
whole detection-to-restart gap was unnecessary. The report references this
judgment as `confirmation:1`. Silence, cancellation and a review label do not
establish avoidability.

Read `wall_us` for non-overlapping microseconds. Its order breaks ties:
validation, independent review, repair, implementation, CI, owner wait,
dependency wait, then confirmed avoidable delay. Thus time during another
worker's active check does not increase avoidable waiting. `evidence` retains
overlaps for inspection. Interval offsets are relative to `start`.

Native edit tools count as implementation. A paired tool description starting
with `Repair review finding` identifies a repair. Direct sensor, init,
validation and pytest commands identify checks. `Wait for CI`, `Wait for
owner` and `Wait for dependency` identify waits; direct `gh pr checks` and
`gh run watch` calls also count as CI. Reviewer time requires correlated
`code-review-subagent` events in the same timestamped attempt. A matching
reviewer abort ends activity even if its tool wrapper fails later. If native
`durationMs` disagrees with the timestamp interval by at least one millisecond,
the report excludes the interval and identifies both records. A verdict is a
point, not a duration.

Inspect `exclusions` and `unknown_intervals_us`. Terminals after the observation
end cannot complete a call. Confidence is limited when time is missing or
records are excluded. Coverage divides attributed time by **all** elapsed time.
`meets_95_percent` is descriptive, never a gate. The synthetic parallel pilot
in `tests/src/test_delivery_timing.py` attributes 95 of 100 seconds at the
threshold and checks both sides.

A zero in `wall_us` means no time allocated, not proof of inactivity. `null`
means a signal is unavailable. [Review rounds](observability-and-trace-schema.md#retained-reporting-helpers)
group verdicts, not attempts. Actionable failed rounds are a defect signal,
not a defect count. Per-worker cost is the cumulative nano-AIU change from
the last checkpoint at or before start to the last observed sample inside
the window. Missing baselines and counter resets give `null`, not zero.

## Commands

Work from the checkout or developer installation root with Bash, Git and
`jq`. **Use only trusted repository manifests.** The runner executes shell
commands. Validation checks the manifest structure, not whether a command
is safe. Choose the command that answers your question.

**Check the manifest without running its grader:**

```bash
bash tests/evals/bin/validate-manifest.sh tests/evals/manifests/scripts/l0-feature-list.json
```

**Run one case** and read `status` and `blocking_decision` in the result.
A zero exit can include a warning or a case that did not run.

```bash
bash tests/evals/bin/run-evals.sh tests/evals/manifests/scripts/l0-feature-list.json
```

**Run the full L0 suite** when you need all the reports. It includes the
case above. Each scorecard is a separate JSON document.

```bash
bash tests/evals/bin/run-l0-suite.sh
```

| Command | Input and output | Exit behavior |
| --- | --- | --- |
| [validate-manifest.sh](../tests/evals/bin/validate-manifest.sh) | One JSON manifest; prints `valid_manifest` on success or a diagnostic on failure. | `0` valid, `1` invalid/missing manifest or missing `jq`, `2` usage error. |
| [run-evals.sh](../tests/evals/bin/run-evals.sh) | One manifest; executes `grader.command` and writes one JSON scorecard to stdout. | `1` for a blocking case failure; invalid manifests and unavailable grader executables emit warning rows with `0`. Usage errors return `2`; missing runner dependencies can fail without a scorecard. |
| [run-l0-suite.sh](../tests/evals/bin/run-l0-suite.sh) | Optional manifest directory; runs its sorted `l0-*.json` manifests, defaulting to the shipped scripts directory. Emits each scorecard separately, not a combined JSON array. | `1` for a blocking result, nonzero runner exit, missing scorecard, or malformed/mismatched result; `2` for usage, missing dependencies, or no matching manifests. |

The five shipped manifests cover feature-list validation, the harness contract,
issue scaffolding, lifecycle order, and review gates. Graders own their fixtures
and assertions. The runner does not execute `fixture.builder` separately.

Ordinary source gates run functional sensors once through discovery. They do
not rerun the full L0 suite to generate reports. Small recording workloads
protect runner/manifest wiring and installed-package behavior without duplicating
functional execution. Explicit suite execution still runs the shipped graders
and shares the [900-second hard test budget](HARNESS.md#shared-test-execution-budget);
600 seconds is a performance target.
Scorecards go to stdout; saved run-specific output is local evidence, not
committed baseline data.

## Manifest contract

The [validator](../tests/evals/bin/validate-manifest.sh) is the executable
authority. Required, non-null fields are:

```text
id schema_version target capability boundary fixture expected_outcome grader blocking
```

* `boundary` is `script-lifecycle`, `skill-trigger`, `skill-artifact`, or
  `skill-behavior`. Accepted vocabulary does not imply delivered skill evals.
* `blocking` is a JSON boolean.
* `fixture` is an object. `type: generated` requires `builder` and forbids
  a non-null `path`; `type: static` requires `path` and forbids a non-null
  `builder`.
* Optional metadata such as `trials`, `threshold`, `source_dataset`, and
  `contract_refs` is accepted, but is not interpreted by the local runner.
  Validation is not a full type/schema check of every field.

For example, the shipped
[feature-list manifest](../tests/evals/manifests/scripts/l0-feature-list.json)
uses `grader.type: shell` and
`grader.command: bash tests/scripts/validation/test_feature_list_check.sh`.
The runner executes that command once; it does not implement repeated trials,
threshold scoring, or grader-type dispatch.

## Scorecard contract

The [runner](../tests/evals/bin/run-evals.sh) emits schema version `1`, suite
`l0`, and exactly one `results` row per manifest:

| Field group | Emitted content |
| --- | --- |
| Run identity | `schema_version`, `run_id`, `commit_sha`, `runtime`, `runner_version`, `suite`, `manifest_path`, `manifest_version` |
| Provenance | `tool_versions` for Bash, Git and `jq`; `fixture_path`, `fixture_version`, `fixture_hash`, and `dataset_version` are currently null |
| Redaction | `checked`, `secrets_found`, `environment_identifiers_found` |
| Result | `case_id`, `target`, `capability`, `boundary`, `label`, `prediction`, `observable_signal`, `grader`, `status`, `blocking_decision`, `trials`, `duration_ms`, `skip_reason`, `failure_type`, `evidence` |
| Aggregates | `total_cases`, `passed`, `failed`, `skipped`, `false_positive`, `false_negative` |

Compare `label` (the expected outcome) with `prediction` (the runner status).
The runner observes the exit code, not an independent assessment of the
result. It reports `observable_signal: ["exit_code"]` and `trials: 1`.
Duration has whole-second resolution. Zeros for false positives and false
negatives are placeholders, not accuracy measurements.

| Condition | Status / failure type | Blocking decision |
| --- | --- | --- |
| Grader exits `0` | `pass` / null | `pass` |
| Grader exits nonzero | `fail` / `target_failure` | `block` if `blocking: true`, otherwise `warn` |
| Manifest validation fails | `invalid_manifest` / null | `warn` |
| Grader executable is unavailable | `not_run` / `environment_missing` | `warn` |
| Secret-shaped captured evidence | `fail` / `redaction_failure` | `block` if `blocking: true`, otherwise `warn` |

Secret-shaped output is checked before ordinary grader status. It is emitted
only after successful redaction and a clean backstop scan; otherwise evidence
is withheld. `environment_identifiers_found: false` is not proof that arbitrary
environment identifiers have been audited.

The suite accepts `infrastructure_error` rows for compatibility, but the current
runner does not generate them. `RUN_EVALS_RUNTIME` accepts `local`, `github-pr`,
`github-actions`, and `azure-l1-nightly`; unknown values normalize to `local`.
These are output labels, not execution backends. No Azure scheduler, live-model
evaluation, or internal VS Code selector observation is provided by these tools.

## Representative workflow evaluation (#571)

This bounded record accompanies the runtime, policy and guide deliveries
#572–#574. **No controlled model-adherence evaluations were executed.**
The evidence below separates observed issue delivery, executed deterministic
CLI fixtures and semantic/tabletop walkthroughs. It does not establish prompt
adherence, cross-host reliability, comparative quality, cost or success rates.
There are no controlled model trial results, model comparisons or inferred scores.
This is a historical record: #580 supersedes the one-feature-per-session
stopping policy observed below, without rewriting what those deliveries did.

| Path | Evidence kind | Observed outcome or walkthrough result | Stop / limitation |
| --- | --- | --- | --- |
| Read-only review | Tabletop of the routing map and guide | A question/review routes directly to an answer, without issue creation, worktree or publication. | No model task executed for this path; the expected stop is the answer. |
| Chat-driven edits | Tabletop of lifecycle authorization | Missing issue-creation authority requires a draft and owner decision before implementation; an approved issue needs no repeat handshake. | Declined/unclear authority stops edits. No controlled authorization prompt run. |
| Resumed feature | Observed #572 delivery, [PR #576](https://github.com/weijen/agent-delivery-harness/pull/576) | Resumed preflight initially hit a tooling download failure; recovery used the existing synced environment without gate skips. The next criterion received scoped evidence before commit/push. | The earlier one-feature session stopped with unfinished work; continuation followed explicit owner authorization. This is a delivery observation, not a benchmark. |
| Final-feature closeout | Observed #573 delivery, [PR #577](https://github.com/weijen/agent-delivery-harness/pull/577) | All three criteria passed; preparation preceded independent full review, exact-candidate approval, shared-budget final validation, publication, green CI, confirmed merge and main-checkout closeout. | Historical trace-field warning was retained and disclosed, not rewritten or presented as a clean trace check. |
| Scoped repair | Executed [currency fixture](../tests/scripts/validation/test_verdict_currency_gate.sh), plus #572 tracking repair | Two originally reviewed features receive a one-feature product repair. Approval accepts justified candidate-bound carry of the unaffected original verdict; missing/stale/mismatched carry and later affected content are rejected. The real tracking-only repair also obtained independent confirmation. | CLI fixtures use synthetic verdicts, not an actual model's independence judgment. Scripts validate attribution/currency, not the truth of a rationale. |
| Optional-only feedback | Tabletop of acceptance policy and recovery diagram | Two optional observations do not create mandatory repair items or debt; an otherwise passing four-verdict review proceeds to approval. | No controlled reviewer prompt executed. Unsupported suspicions remain advisory, not automatic MAJOR findings. |
| Blocked CI/merge | Executed [merge CI fixture](../tests/scripts/lifecycle/test_merge_pr_ci_gate.sh) and [guardrail fixture](../tests/scripts/lifecycle/test_post_pr_guardrails.sh) | Pending, failing and empty checks refuse merge without a merge call; green checks permit it, but unconfirmed merge state blocks cleanup. Guardrails cover round exhaustion, structural-red and green-freeze stops. | Fake GitHub boundaries prove deterministic refusal, not model waiting behavior or live provider reliability. Human releases are not automatically granted. |

### Newcomer walkthrough findings

The normal-path walkthrough starts at README, follows the central guide, enters
the printed issue worktree and selects one criterion from issue body/comments.
At #574 it exposed the then-required one-feature stop after commit/push,
all-pass continuation, exact-candidate approval and final **applicable**, not
full-inventory, validation. Onboarding hands off after startup; host invocation
remains in its own guide. The old repo-wide progress advice was replaced with
issue authority and local per-issue tracking.

The repair walkthrough follows a required finding through scoped checks,
one-at-a-time repair items when needed, scoped independent review, explicit
unaffected carry, approval and final validation. It also follows a failed final
gate back through repair/review/approval and pending/red CI or a green merge
failure to the correct wait/stop/human-ruling boundary. Optional-only feedback
has a direct non-remediation path. These are semantic walkthroughs, not model runs.

An initial control-file structural check failed when cleanup removed a consumed
handoff heading. Restoring that compatibility anchor and historical
`feature_start` tolerance made the existing sensor pass; this unfavorable result
was retained in local evidence. No prose-pinning tests were added. Existing
structural/link/contract checks protect references and layout, not instruction
following. The two journey diagrams were reviewed as editable Mermaid source;
no Mermaid renderer/parser was installed, so rendering was not executed.

Operational ownership remains with the
[agent lifecycle](../.github/instructions/harness.instructions.md);
the [central human guide](HARNESS.md#lifecycle) explains the journey.
Official [prompting guidance](https://developers.openai.com/api/docs/guides/latest-model/gpt-6-astra.md)
informed conflict auditing, explicit topology and calibrated verification.
It does not replace this harness's single delivering agent plus independent
reviewer or supply missing model-evaluation evidence.

## Blocked-review recovery evaluation (#578)

The following bounded **delivering-agent semantic walkthroughs** evaluate the
recovery rule separately from deterministic gate behavior. They are not isolated
model trials, measured adherence rates or cross-host benchmarks. Fresh-context
review may probe them separately; only its actual recorded results, not this
table, can support claims about that probe.

| Input at blocked review/approval | Walkthrough outcome | Coverage and limit |
| --- | --- | --- |
| Required integration verification is missing; no human replan request | Keep approval blocked, execute the missing verification, repair if needed and return through applicable review. No automatic replan or synthetic failed verdict. | Original requirement stays required. Executed shell fixtures separately prove that missing review/state and a plan edit cannot grant approval; they do not judge natural-language intent. |
| Owner explicitly forbids the planned provider, requests a permitted equivalent, and retains the required outcome | Treat the authorized constraint as authoritative without calling the forbidden provider. Assess alternative feasibility and dependencies; record reason, conditions and old-to-new requirement/item mapping; replan affected work only. | Preserve unaffected completion and applicable carry. Required implementation, tests and actual review remain due; neither an owner constraint nor a new plan is approval. If feasibility is unknown, clarify/check rather than claim success. |
| Human says the current approach is impossible but provides no support for a technical condition | Keep approval blocked; check the claim where feasible or seek clarification. If justification remains insufficient, repair the existing approach; if it is genuinely impossible, resolve the assumption/scope rather than endlessly retry. | No silent requirement removal or weakening. An explicit owner-approved issue change is necessary for changed requirements. This semantic judgment is not shell-enforced. |

Executed regression boundaries are
[strict/default completion](../tests/scripts/validation/test_feature_list_check.sh),
[approval and recovery](../tests/scripts/validation/test_review_gate.sh),
[unchanged-HEAD publication](../tests/scripts/lifecycle/test_create_pr_sensor_gate.sh),
and [supported review currency/carry](../tests/scripts/validation/test_verdict_currency_gate.sh).
They use isolated synthetic state/review records, not fabricated real approvals.
The [central recovery diagram](HARNESS.md#human-requested-replanning-at-blocked-review)
shows the narrow branch. Rendering/parser checks, when executed, validate diagram
syntax and layout only; neither those checks nor prose/link sensors establish
agent judgment.

## Continuous-delivery policy evaluation (#580)

The current [session scope](../.github/instructions/harness.instructions.md#1-session-scope)
supersedes the historical feature-boundary stop above. The bounded semantic
walkthroughs below assess the control files, session prompt and guide together.
They are manual reasoning over the policy, not executed model trials or a
workflow engine's transition tests.

| Scenario | Walkthrough result | Boundary retained |
| --- | --- | --- |
| Two required features, full issue authorized | Verify, commit, push and update F1; immediately select F2, then review and closeout when all required items pass. | One active criterion at a time; no routine request between features. |
| Review or final validation requires a repair | Diagnose, repair with scoped checks, obtain relevant re-review and approval, then final validation and publication. | No gate bypass or automatic human handback for a recoverable failure. |
| Explicit one-feature-only request with F2 remaining | Complete the requested feature and its commit/push/progress steps, then stop and report F2 as unfinished. | Do not publish the incomplete issue or reinterpret narrow authority as full delivery. |
| User pauses or cancels an approved delivery | Follow the latest instruction and preserve the actual state rather than continuing toward the earlier endpoint. | Issue approval does not override a later narrower instruction, including after resumption. |
| PR-head CI is pending | Wait for checks, then continue according to their actual result. | Pending is neither completion nor permission to merge; failures retain existing escalation limits. |
| Missing authority, unsafe action or reached escalation cap | Stop the affected unsafe transition, preserve actual progress and identify the required owner decision. | Continuous delivery grants no scope expansion, guardrail release or fabricated green. |
| Compaction or resumed context after F1 | Recover issue authority, explicit endpoint, candidate and evidence, then continue F2 under the existing objective. | Context loss does not grant new authority or require a routine authorization handshake. |

Existing deterministic sensors cover different, narrower claims:
[review-first lifecycle](../tests/scripts/validation/test_review_first_lifecycle.sh)
exercises repair, candidate approval, final evidence and publication using real
local scripts and fake remote boundaries;
[post-PR guardrails](../tests/scripts/lifecycle/test_post_pr_guardrails.sh)
exercises enforced stop/release conditions. Structural documentation and re-anchor
checks protect references and layout, not semantic instruction following.
Execution results belong in the issue's runner-owned evidence and delivery report.
No new prose-pinning tests or controlled model-adherence evaluations are added.

## CI and retained history

The [source smoke workflow](../.github/workflows/harness-smoke.yml) runs applicable
functional sensors and
[customization frontmatter validation](../tests/evals/bin/validate-customization-frontmatter.sh).
Frontmatter validation protects file structure, not skill selection or behavior.

The active evaluation roadmap and L0/L1 research documents were deleted under
#546. Existing [archived evaluation research](archive/evaluation/README.md)
remains historical; links to deleted proposals pin their last upstream revision.
It is not an additional lifecycle gate or delivery commitment.
