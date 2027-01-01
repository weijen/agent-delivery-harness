# Deliver big work as parent and child issues

Use this guide when an issue needs a split or parallel work would save time. An **orchestrator**
splits the parent issue into child issues, and one **worker** session delivers each
child with the normal [lifecycle](../.github/instructions/harness.instructions.md).
The rule of one delivering agent and one reviewer still applies inside each issue.

- Orchestrator: [plan](#plan), [run](#run-the-children), then [finish](#finish-the-parent).
- Worker: go to [deliver a child](#deliver-a-child).
- Owner: to run all of it unattended, see [the launcher](#run-the-children-with-the-launcher).

A normal parent has one level of children. A batch can include a large child and
that child's children, for three levels total: batch, parent and child.

## Status labels

Each child has exactly one of these labels: `status:todo`, `status:in-progress`,
`status:in-review`, `status:done` or `status:blocked`. Change it with:

```sh
./scripts/issue-status.sh <child> in-progress
```

## Plan

1. Read the parent issue, its comments and everything it links to.
   [Assess parallel work](../.github/instructions/workflow-tiers.instructions.md#assess-parallel-work)
   even if one session can finish it. Keep one issue if a split is neither
   required nor worthwhile.
2. Check that the finished parent will work by itself and that one reviewer can
   understand all of it. If not, propose more than one parent.
3. Split the parent. Each child is a useful result that one session can finish and
   that is worth its own review. Put shared parts, such as the data model, in an
   early child. Children that change the same files must run one after the other.
4. Post the plan as one comment on the parent: the reason for the split, the order
   and what can run at the same time, the full text of each child, where each
   parent requirement is covered, and the main risks.
5. Stop until the owner approves the plan. Before that, create no issue, branch or
   worker.

The owner approves once. This approval covers creating and delivering every child
in the plan, and finishing the parent. Later, decide from the parent issue and record
the decision. Ask the owner only when the requirements or the approved plan must change.

## Deliver a batch

Use a batch for an authorized list of separate issues. The batch issue coordinates
the work; it has no branch or pull request. Add the `batch` label so the launcher
tells its orchestrator and workers to start from `main`, without a parent branch.

1. Check the full input list before starting work. Accept issue numbers or links.
   Confirm that every issue exists in this repository and is open. Report any
   closed, missing or other-repository issue, and start nothing until the list is
   valid.
2. Read each issue and its comments. Keep its text unchanged. Find duplicates.
   Before making one issue wait for another, compare the files each will change
   and link the prerequisite with GitHub's **blocked by** relation.
   Report cycles before starting work. Leave an issue under its
   existing parent unless the owner agrees to move it; link to it instead.
3. Put issues that change the same files in one delivery issue or make them run
   one after another. Record evidence for each original issue. Start only
   independent issues or groups in parallel. For one or two simple issues, use
   the normal lifecycle without a batch issue.
4. Use the owner's list as authorization. If an issue needs an owner decision,
   ask about that issue and keep it from starting; independent authorized work
   can continue.
5. Create the batch issue with the checked list, groups and dependencies, then
   add the `batch` label. Link each original issue to the batch. Mark only
   unblocked work `ready`. Each issue or group follows the normal lifecycle and
   merges directly into `main`; a blocked issue delays only its dependents.
6. Close each original issue only after its own acceptance criteria pass and its
   evidence is recorded. When all work is complete, comment once on the batch
   issue with every result and expert decision, then close the batch issue.

If no remaining issue can start, the launcher exits with a nonzero status and
lists each open issue and what it waits for: an owner answer for
`status:blocked`, an open blocked-by issue, or the `ready` label. It also prints
the logs path. Resolve blockers or ask the owner; do not start dependent work early.

### What a child issue contains

A worker sees only its own issue, so the text must be complete:

- the goal
- a short name for the status map on its own line, for example `Short name: Print routes`
- the exact requirements, with links to their source
- the contracts it must keep
- the acceptance criteria
- what is out of scope
- the parent branch name

Write down exact text, limits and order when they matter. A worker cannot guess them.

## Run the children

1. Start the parent with `./scripts/start-issue.sh <parent>`. In its worktree, push
   the new branch with `git push -u origin HEAD`. This is the parent branch.
2. Create each child with
   `gh issue create --parent <parent> --blocked-by <children> --title "..." --body-file <file>`.
   Omit `--blocked-by` if it waits for nothing. Then set its status to `todo`.
3. Start every child whose dependencies are merged into the parent branch and have
   passed step 4. Give each child its own new session in the main checkout, with this
   request: "Deliver issue `<child>` as the worker in `docs/parent-issues.md`."
4. After every child merge, run `git pull --ff-only` in the parent worktree and test
   the combined code. Repair and push any problem before you start more children.
5. If a worker stops, read its last comment, its branch and its worktree. Correct the
   issue if needed, then start a new session that continues the work, or finish the
   child yourself as its worker. Keep finished work. Other children can continue.

## Run the children with the launcher

This is optional. `./scripts/fleet.sh` starts the orchestrator and every worker, so nobody
has to start sessions. Each session is a separate Copilot process on this computer, and
each child has its own worktree. It needs macOS or Linux, `jq`, `pgrep`, the Copilot CLI
and a `gh` login. It needs no Docker and no extra token.

**Run.** After the owner approves the plan, start this in the main checkout:

```sh
./scripts/fleet.sh run <parent>      # continues until the parent is closed
./scripts/fleet.sh status <parent>   # in another terminal
```

You can stop `run` with Ctrl+C and start it again. The sessions continue without it.
It ends with an error if nothing is running and nothing can start. Sessions stop while
the computer sleeps, for example when you close the lid.

**Orchestrator.** The launcher already runs. Do not start it or any session yourself. Add
the label `ready` to each child that can start, or to a stopped child that must continue,
then end your turn. The launcher wakes you when a child closes or its worker stops.

- Lower the default worker limit only for a reason. Record it on the parent issue.
- After each merge, mark all children that can start now as `ready` together.
- If later children would require a long check to run again, run it at the end of
  the parent instead. Do not delay children for checks such as ten repeated test runs.

**Workers share this computer.** Use your own ports, test databases and temporary folders.
Stop only processes that you started. Activate the GitHub account of the project before
you use `gh`, as in every issue.

**Waiting.** Workers and orchestrators: start the tool description with `Wait for`
and name the reason, for example `Wait for CI`. Do not include credentials.
The launcher reads tool events, not silence. It logs each long wait once in
`events.log` and shows it in `fleet.sh status`. Work starts a new interval.
A final check has its full 15-minute budget. A warning does not stop or restart a session.

**Review handoffs.** In process mode, `fleet.sh run` also watches local Copilot
CLI events every ten seconds, independently of GitHub polling. A stopped
reviewer can leave its worker running. Check `fleet.sh status <parent>` and
the parent's `events.log` for a coordinator alert. Check the owner's intent
before acting on a cancellation. Observation never starts a replacement or
counts as a verdict.

The observer joins `code-review-subagent` start and terminal records by tool
call, and compares the prepared revision with the handback trace. A returned
review without a matching verdict still needs the delivering agent. Waits
use the tool's description (`Wait for CI`, `Wait for dependency` or `Wait for
owner`) until that call finishes. A long silence alone is not an exit.

After a confirmed automatic restart, the local status page shows when the
worker resumed alongside its current state. The time describes a past event,
not proof that the worker is still running.

The private `activity.json` snapshot contains identifiers, times and states,
not prompts, tool output or failure text. Stopping the launcher stops local
observation. Restart it to reconcile retained events; a gap is not evidence
of idle time. Container sessions, standalone editor chats and hosts without
these process and reviewer signals cannot confirm nested activity here.

### One recovery attempt for a crashed worker

Recovery is off by default. For already authorised process-mode work, start
the launcher with `FLEET_RECOVER_ONCE=1 ./scripts/fleet.sh run <parent>`.
This does not change who can approve work. It does not apply to containers,
the orchestrator or sessions started before opt-in.

The supervisor holds the worker's slot and an exclusive local issue lock.
Only a confirmed fatal process signal (abort, bus error, illegal instruction,
arithmetic exception or segmentation fault) can trigger recovery. The
supervisor compares the parent and issue instructions with the originals,
checks dependencies, the issue worktree and current PR, then reserves one
attempt. A retained session, a later user message, incomplete events, edits,
a changed candidate or a guardrail stop require a coordinator check.
Ordinary exits, deliberate stops and missing heartbeats do not grant permission.

To prevent an automatic retry, create an empty `pause` file in the worker's
`.copilot-tracking/fleet/<parent>/<issue>/` directory. This does not kill
an active worker. Check the reason in the parent's `events.log` before any
manual continuation. A `dispatch.claim` consumes the original request even
if the `ready` label survives. Only after explicit reauthorisation, stop the
launcher, verify the worker is gone and move that claim aside for this
issue. Clear any authorised pause and use the normal manual workflow with
recovery off. Do not remove a `recovery.claim` to repeat an attempt.
A running worker owns its review: the CLI cannot safely inject another
reviewer, so an interrupted handoff needs coordinator attention.

Only a matching native session resume within 120 seconds counts as recovery.
The worker's private `recovery.jsonl` records the outcome, candidate and
next step. Retrieve an outstanding review result before acting on the PR,
even if CI is green. For an open PR, resume the CI watch or verify the
existing approval and final validation for that exact commit. A merged PR needs
only verified closeout. Recovery never replaces the existing approval,
validation, CI or escalation controls.

**Large issues in a batch.** Add the `large` label to a batch child that needs its
own parent branch and children. Keep it unready until its split is approved. The
batch launcher starts the existing parent launcher for it; that launcher delivers
its children from the parent branch. Only direct batch children start from `main`.
All worker sessions share `FLEET_MAX_WORKERS`; orchestrators do not count. Separate
launchers can briefly exceed the limit by one if they check at the same time.
Batches with a `large` child require `FLEET_RUNTIME=process`; the launcher rejects
container runtime before it starts a session. A large child's children cannot be
large or have children of their own. Batch `status` also shows each large child's
launcher status and its workers.

**Know the limits.** Sessions use your personal Copilot setup: hooks,
plugins and MCP servers. A worker runs without permission prompts. It can reach everything
that you can reach: your files, your accounts and the network. Text from issues can
influence it. Use this only where you trust who can write there. If that is not enough
protection, use containers.

| Setting | Meaning |
| --- | --- |
| `FLEET_BOARD` | GitHub Project number under the repository owner. Your `gh` login needs the `project` scope. The launcher and `issue-status.sh` use the [same sync command](../.github/skills/project-status/SKILL.md) and its `Harness status` field, not the built-in `Status` field. |
| `FLEET_MAX_WORKERS` | Default: `5` workers, with the brief exception for simultaneous checks described above. Set a lower limit if the computer runs low on memory. |
| `FLEET_WAIT_MINUTES` | Report a wait after this many minutes (positive integer, default `20`). |
| `FLEET_MODEL` | The orchestrator and workers use `gpt-6.3-astra` by default for new and continued sessions. Set another model or use `FLEET_MODEL=` to let Copilot choose. |
| `FLEET_REVIEW_MODEL` | Initial and repair reviews use Claude Opus 5.6 by default. Set another model or leave the value empty to use the worker's model. If the requested model is unavailable, the reviewer uses the worker's model and records the fallback. |
| `FLEET_RUNTIME` | `process` (default) or `container`. A parent keeps the one it started with. |

A different model can catch mistakes the worker missed. We use Opus only for reviews because
one call counted as 15 premium requests in a small test, compared with 1 for Astra.

The logs are in `.copilot-tracking/fleet/<parent>/` of the main checkout, where Git ignores
them. The file `id` in the folder of an issue names its Copilot session. To see the
session, wait until it ends, then use `copilot --session-id <id>`. To stop one worker:

```sh
id="$(cat .copilot-tracking/fleet/<parent>/<issue>/id)" && [ -n "$id" ] && pkill -f "[-]-session-id $id"
```

### Use containers

Set `FLEET_RUNTIME=container` to run each session in its own Docker container. Choose this
when workers must not reach your files and accounts, for example when they run unattended
for a long time. It costs more preparation. Check first that the image has the tools and
package settings of the project, and that the final gate fits its time budget there: an
image for another processor type is much slower.
Do not use this runtime for a batch with a `large` child; cross-launcher worker counting
requires `FLEET_RUNTIME=process`.

**Prepare once.**

1. If the project needs more tools than Node.js, Python, Git and the harness tools, build
   `docker build -t harness-fleet scripts/fleet`, then your own image `FROM harness-fleet`,
   and name it in `FLEET_IMAGE`. Otherwise the launcher builds its image when it needs it.
   If this computer cannot use the public npm registry, set `NPM_CONFIG_REGISTRY`.
2. Create a [fine-grained token](https://github.com/settings/personal-access-tokens/new)
   for this repository only. Contents, issues, pull requests and workflows need write
   access; actions and commit statuses need read access. Create a second one with only
   the account permission **Copilot Requests**.
3. Save them in the keychain as `fleet-<repository name>` and `fleet-copilot`. On macOS:
   `security add-generic-password -a "$USER" -s fleet-copilot -w`. On Linux:
   `secret-tool store --label=fleet service fleet-copilot`. `FLEET_REPO_KEY` and
   `FLEET_COPILOT_KEY` select other names.

Containers have no host folders, Docker access or host signing key, but they can use the
internet. Everything in the repository, including text from issues, can influence a session
that holds the repository token. Commits are signed with a key made in the container, so
GitHub shows them as unverified.

The launcher removes the container of each finished child, and at the end the
orchestrator's container and its own image if nothing uses it. It saves the session logs
first. The container of an open issue stays, so that its worker can continue. Your own
image also stays.

## Deliver a child

Before each feature, before the final gate and after a long wait, read new
comments on your issue with one REST request. Activate the project account
first. Set `issue` to your issue number and `since` to the UTC timestamp
of the last comment you read (or the issue creation time if none).

```sh
gh api "repos/{owner}/{repo}/issues/${issue}/comments?since=${since}&per_page=100" \
  --jq '.[] | [.updated_at, .user.login, .body] | @tsv'
```

Treat comments from the owner or coordinator as advice. Continue from your
current work without restarting the session.

1. Read the issue and its comments. Start it from its parent branch, as shown in
   [Child issues](HARNESS.md#child-issues). Set the status to `in-progress`.
2. Follow the full lifecycle. Set `in-review` when the independent review starts.
3. After the merge and `finish-issue.sh`, comment what you delivered and what later
   children must know. Set `done`, then close the issue.

Change only what this child needs. If the issue is wrong, too big or needs work from
another child, push your finished work, set `blocked`, comment the exact reason and stop.

## Finish the parent

1. When all children are closed, write the parent's `feature_list.json` from its own
   acceptance criteria. The approved split already answers the rule to stop above
   ten features. Six to ten features can continue with a recorded reason why
   the parent remains one reviewable issue. Repair items do not count.
2. Test complete user journeys on the combined code, especially where the children's
   work meets. Repair what you find.
3. Continue the lifecycle at preparation. Set `CREATE_PR_NO_REWRITE=1` for both
   `create-pr.sh --prepare` and `create-pr.sh`, because the parent branch is shared
   and its history must not be rewritten.
4. Ask the independent reviewer to start from the original parent request and check
   that the parts work together. It does not repeat the child reviews. The exposure
   check still covers the whole diff.
5. Merge into `main` after green CI and close out the parent as usual.
