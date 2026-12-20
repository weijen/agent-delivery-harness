# Which writing guidance helped readers find the next action?

The third revision won all three reader tasks in the final blind comparison.
It scored **29 points above the original README, 13.5 above the setup guide
and 12.5 above the lifecycle guide**. It also beat the no-skill rewrite on
each task. One change illustrates what the scores capture: the README put
account binding before the first check that requires it.

This was a [bounded pilot](https://github.com/weijen/agent-delivery-harness/issues/617),
not a test of general writing ability. It measured a judge's assessment of
task support, not human completion times or success rates.

## Reproduce the comparison

Use `git show <revision>:<path>` at
`7fe3740c58b5fae4f8987f771b5d92e7880eac5d` for all inputs. Each round started
with those files, never the last draft. Keep the Markdown files separate:

| File | Reader task |
| --- | --- |
| `README.md` | A newcomer understands the harness and chooses a next step. |
| `docs/getting-started.md` | An adopter completes setup and starts an issue. |
| `docs/HARNESS.md` | A contributor finds and follows lifecycle and recovery procedures. |

One writer (`gpt-6.3-astra`) used one continuous context. The fixed brief was:

> Revise each original Markdown document for the reader task below. Focus on
> the route from entry to first successful action and recovery. Preserve
> operational detail, commands, links, anchors and safety. Leave useful
> reference material intact. Apply supplied guidance if present.

Write the control first, before reading `.github/skills/document-writing/SKILL.md`.
Then use that file at baseline (round 1), with the first revision below
(round 2), and with both revisions (round 3). These are Git blob IDs:

| Round | Skill | Change and reason |
| --- | --- | --- |
| 1 | `35f18b5d862a11ab7360986c2ae8f8dfc91cc94d` | Existing guidance: plan for a reader, use direct prose, verify facts and visuals. |
| 2 | `6ba3985ab92cf04306e0e4a5d40f20c04158e695` | Add entry choices, consistent numbering and a walkthrough from the actual starting state. Check prerequisites, link destinations and partial versus complete checks. The first setup summary sent step 4 to section 5. |
| 3 | `7a0a187ee9728d0295c63ebfaa0d0caee8e3e227` | Test the uninterrupted reading path, relocate uncommon details without moving safety limits away from decisions, separate alternatives and give recovery cues. Routing alone still left installer history between the first two steps. |

The owner authorized exactly three scoring calls as an exception to the
single-agent lifecycle, separate from delivery review. Each used a new
Claude Opus 5.5 agent (`claude-opus-5.5` selected at invocation, not a repo
setting). The agents could not independently attest to their backend IDs.
Shuffle complete sets with Python `random.SystemRandom().shuffle`, copy to
neutral folders and supply only the paths in the order below, tasks and
grading instructions. Do not supply the mapping, iteration, rationale,
feedback or earlier grades. Restrict reading to those files; no Git or edits.
Compare folders by content to recover the key **after** scoring.

Grade each file independently, 0 unusable, 5 usable with significant effort,
10 fully meets reader needs. Give a reason for each grade, a total and
concrete weaknesses. Flag technical regressions. Reward useful visuals and
restraint rather than diagram count. Look for a specific reader, supported
claims, preserved intent and no filler or invented experience. Do not infer
provenance.

## Grades and blind key

Each cell lists **accuracy and completeness / clarity and readability /
reader usefulness / natural voice / structure and navigation / visual
communication**, then the weighted total out of 100. Multiply by
3, 2, 1.5, 1.5, 1 and 1 respectively and sum. The last column averages
the three totals equally. Recomputed totals take precedence over judge
rounding or arithmetic (for example, Q lifecycle was reported as 70).

| Round, folder, identity | README | Setup | Lifecycle | Mean |
| --- | --- | --- | --- | ---: |
| 1 J skill 1 | 7/7/8/7/8/5 **70.5** | 7/5/6/6/6/3 **58** | 8/5/7/5.5/7/7 **66.75** | 65.08 |
| 1 K control | 7/6/7/6/6/5 **63.5** | 7/5/6/6/5/3 **57** | 8/5/6.5/5.5/6/7 **65** | 61.83 |
| 1 L original | 5.5/6/6/6/6/5 **57.5** | 7/4.5/5/5/5/3 **53** | 8/4.5/6/5/5/7 **61.5** | 57.33 |
| 2 P original | 6/6/6/6/6/5 **59** | 6/4/5/5/5/5 **51** | 8/4/6/5/6/8 **62.5** | 57.50 |
| 2 Q skill 2 | 8/7/8/7/8/6 **74.5** | 8/5/7/6/7/6 **66.5** | 8/5/7.5/6/8/8 **70.25** | 70.42 |
| 2 R control | 7/7/7/7/7/5 **68** | 6.5/5/6/6/6/5 **58.5** | 8/4.5/6.5/6/7/8 **66.75** | 64.42 |
| 3 U skill 2 | 8/8/8/7/8/6 **76.5** | 8/6/7/6/6/6 **67.5** | 8/5/7/5/8/8 **68** | 70.67 |
| 3 V control | 6/7/6/6/6/5 **61** | 7/6/6/6/5/5 **61** | 8/5/6/5/7/8 **65.5** | 62.50 |
| 3 W original | 5/6/5/6/5/5 **53.5** | 7/6/6/6/5/5 **61** | 7/5/6/5/6/8 **61.5** | 58.67 |
| 3 X skill 3 | 9/8/9/8/8/6 **82.5** | 8/7/8/7/8/6 **74.5** | 8/6/8/6/8/9 **74** | 77.00 |

| Current draft minus comparison, same judge | README | Setup | Lifecycle |
| --- | ---: | ---: | ---: |
| J minus L / K | +13 / +7 | +5 / +1 | +5.25 / +1.75 |
| Q minus P / R | +15.5 / +6.5 | +15.5 / +8 | +7.75 / +3.5 |
| X minus W / V | +29 / +21.5 | +13.5 / +13.5 | +12.5 / +8.5 |
| X minus U | +6 | +7 | +6 |

## Reasons for each assessment

Read each row with the six grades for the same folder above. These are
paraphrases of the blind responses, including observations the judge applied
to a whole group. Judges often gave one reason for several dimensions, not
six independent explanations. For example, a missing prerequisite affects
both accuracy and usefulness. Where they gave no separate reason for a
point difference, especially for voice or visuals, none can be inferred.

### README

| Folder | Judge's reasons |
| --- | --- |
| J | Plain explanation and four reader routes; binding precedes preflight. Shell and L0 descriptions still mislead. A sketch might help but restraint is reasonable. |
| K | Clear opening and binding step, but duplicate links and an abrupt profile transition. Same shell and L0 problems as J. |
| L | Feature list rather than a reader decision. Missing binding makes the first check fail. Also understates shell scope and implies a separate L0 run. |
| P | Missing binding, partial shell check and incorrect L0 description. Feature inventory gives little direction. Profile table helps; no diagram needed. |
| Q | Task table and managed-device route put prerequisites first. Better shell and L0 wording, but still dense and unclear about which tests CI selects. |
| R | Short opening with a next step and binding. No reader table; shell and L0 descriptions still inaccurate. |
| U | Useful task table, account and managed setup in order, accurate L0 scope. Awkward profile introduction and repetition across sections. |
| V | Repeated navigation, no managed-device hint. Labels a partial check as required and implies a separate L0 gate. |
| W | No binding before preflight, inaccurate shell and L0 scope, repeated links without a task table. |
| X | Clear purpose and action table, setup through next step in order, precise shell and L0 distinctions. Profile repetition remains; tables are the only visuals. |

### Getting started

| Folder | Judge's reasons |
| --- | --- |
| J | Goal and checklist help, but numbering diverges and title differs from metadata. Installer history buries setup, Terraform target is wrong and a decision table would help. |
| K | Identifies source and target checkouts; prose route lacks a heading and visual choice. Same long installer detour and wrong Terraform target. |
| L | Generic opening omits binding and a visible title. Dense installer detail, wrong Terraform destination and no quick comparison of adoption paths. |
| P | No clear checkout transition or cloud startup flag. Terraform points to the wrong section. Installer history and layout overwhelm step 1. |
| Q | Starting-state table, preview, managed setup, cloud flag and Terraform link improve the route. Installer detail remains and metadata may duplicate the title. |
| R | Concise checkout directions, but wrong Terraform link, missing cloud startup flag and excessive installer detail. |
| U | Table routes adopters, preview precedes writing and startup explains issue numbers and Azure. Installer history and dense identity prose slow progress. |
| V | No visible heading or table, wrong Terraform destination and no early managed-device, cloud or issue-number guidance. Long installer detour. |
| W | Clear opening, but lacks preview guidance and the same startup and managed-device cues as V. Wrong Terraform link and lengthy installer section. |
| X | Separate upgrade reference and ordered install, ignore rule before binding, explicit tools and recovery steps. Clone path absent from table; dense binding text repeats a warning. |

### Lifecycle

| Folder | Judge's reasons |
| --- | --- |
| J | Task table includes planning. Useful but large flowcharts, dense historical detail and different shell examples make the procedure harder to scan. |
| K | Concise route to three sections misses planning. Same busy diagram, historical material and apparent mismatch between validation examples. |
| L | Abstract opening with no navigation. Useful diagrams but crowded main flow, long sentences and confusing validation variants. |
| P | Accurate body and useful diagrams. General introduction gives no procedure links; issue references and repeated review guidance impede reading. |
| Q | Working links cover planning, diagnostics, repair and CI. Dense body remains; the budget explanation reads awkwardly. |
| R | Short navigation paragraph, but no direct route to planning or CI recovery. Little relief from the dense body. |
| U | Situation table and diagrams help. Issue-number jargon and long sections on repair, tracking and review still impose effort. |
| V | Concise three-link introduction offers fewer entry points. Shares U's dense reference sections. |
| W | Calling the host repository a harness misleads adopters. No task routing; dense body despite useful diagrams. |
| X | Situation and recovery tables, numbered repairs and diagram text alternative make action easier. Review and tracking references remain long and jargon-heavy. |

## Why the results changed

- **README:** The control fixed the missing account step too. Its repeated
  links and the original feature list gave less direction than J's reader
  choices. J still understated shell coverage and described a separate L0
  gate. Q corrected those claims but left an awkward profile introduction.
  X distinguishes a quick check from recursive checks and links successful
  preflight to issue startup. Profiles and gates still overlap. The judges
  gave tables modest visual marks even when they saw no need for a diagram.
- **Setup:** K clarified which checkout to use. J barely beat it, added
  inconsistent numbering and used a title different from the metadata.
  Q fixed the Terraform destination and cloud startup, but its title could
  display twice. X moves upgrade details after setup and separates preview,
  write and update. The new table omits a dedicated row for cloning the
  harness as the project root; that option remains first in step 1. The token
  warning repeats at first use and in the detailed explanation.
- **Lifecycle:** The control linked to stages and failures but missed
  planning. J's table helped; Q distinguished failed sensors, review and CI.
  On regrading, the identical Q/U lifecycle **fell 2.25 points**, including
  lower voice and usefulness scores. X replaces a dense repair paragraph
  with an ordered sequence and pairs the flowchart with text. The long
  review reference and historical issue numbers still cost clarity.

## Correctness before score

Reject a regression regardless of total. Prefer within-judge improvements
and the highest verified mean; prefer a smaller change on ties. X won each
task outright. Use the three X files unchanged, not a blend. Checks against
the original and implementation:

| Reader check | Evidence and result |
| --- | --- |
| Can a fresh checkout pass the first check? | `scripts/lifecycle/init.sh` and `scripts/lib/github-identity-lib.sh` require a binding. W goes directly to preflight; X links the binding first, protects it and distinguishes managed setup. Signing warnings do not waive signing. |
| Can an adopter tell what writes where? | `scripts/install/install-harness.sh` defaults to preview. X separates write and update, retains lock, rejection, ownership and retirement rules, and switches to the target before setup. `scripts/lifecycle/start-issue.sh` prints the path; the numeric example is not a fixed destination. |
| What ran, and what happens on failure? | `.github/workflows/harness-smoke.yml`, `scripts/validation/check-shell.sh` and the lifecycle instructions distinguish applicable CI from a full replay. Extra shell checks in the budget example are compatible with the shorter command, not a second budget. X keeps scoped repairs, re-review, approval, waiting on CI and the green freeze. |
| Did navigation or visual meaning break? | All original headings retained. Local Markdown destinations and fragments resolved; the Terraform link now targets the actual gate. All five unchanged Mermaid blocks rendered to SVG in headless Chromium with Mermaid 11. Adjacent prose, stage and recovery tables, replanning steps and installer rules convey the paths without diagrams. No claim of hosted rendering or external URL availability. |

**ASD-STE100: conformance unverified.** The [official request page](https://www.asd-ste100.org/STE_downloads.html)
identifies Issue 9 (January 2025). The full rules and dictionary were not
available for an authorized review. I checked instruction order, direct
verbs, sentence length qualitatively and consistent technical names such as
worktree. These checks neither establish approved vocabulary nor contribute
a separate standards score.

Stop after the three authorized rounds. The remaining density and repeated
warnings do not justify another pass on these examples. The control's
setup tied the original in round 3; rewriting alone is not a reliable gain.
Conversely, the first judge overlooked body differences, and the last used
diffs for shared text and saw sibling directory names during a size check.
No mapping was supplied. The same writer saw earlier critiques, so practice,
attention and skill effects cannot be isolated. One judge model, position
effects and three related guides cannot establish general effectiveness.
Before broader use, test unfamiliar material with independent writers and
observe readers completing tasks. No automatic rollout.

## Replay the exact drafts

To inspect X, use the [merged pilot tree](https://github.com/weijen/agent-delivery-harness/tree/924d6851c8c6d3ba83475cddf64759b311435648),
not today's `main`. Later edits were not part of the comparison.

To reconstruct any other rewrite, start with a separate disposable export
of the [baseline](#reproduce-the-comparison). Download the raw patch for the
[control K/R/V](document-writing-pilot/control.diff),
[first round J](document-writing-pilot/first.diff) or
[second round Q/U](document-writing-pilot/second.diff).
Run `git apply --unidiff-zero <patch-file>` **only in that
export**. The Q patch includes its skill revision. The originals and J
use the baseline skill file; give no skill to the control writer.
These are historical comparison inputs, not setup instructions.
