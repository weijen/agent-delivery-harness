---
name: project-status
description: 'Show the local status page when asked for status, or sync GitHub issues to GitHub Projects, Azure Boards, Jira Cloud or local JSON.'
---

# Project status

For “show me the status”, run `./scripts/status.sh` and give the owner the
printed local link. Do not sync a board or publish the report. Use
`./scripts/status.sh stop` when asked to stop the page.

Use the steps below only when the owner asks to sync issues to a project board.
GitHub remains the source of truth. A board change does not change an issue or
start an agent.

## Before sync

[Jira Cloud](references/jira.md) is **not verified with a real Jira project**.
It is off by default. Read the available transitions before proposing a mapping.
Ask a person to confirm it. Preview changes before any authorized write.

- Confirm the repository, issue numbers, target project, and authorization.
- Use the existing GitHub CLI identity. Do not copy issue bodies, comments,
  assignees, credentials, or private project details to another service.
- Syncing a private source repository to any target requires the owner's
  explicit approval. After approval, pass `--allow-private-repo`.
- Without a configured board, do not make project changes.

## Run

[Azure Boards](references/azure-boards.md) is off by default and **not verified with a real Azure DevOps project**.
Use the separate preview command in the guide. Propose a mapping from the
available states and wait for a person to confirm it. Never confirm on their behalf.

Run from the repository root. Set `FLEET_BOARD` to keep using the existing
fleet board number, or pass `--project`. Use `--issue` once for each issue:

```sh
python3 scripts/lifecycle/project_status sync --tool github \
  --owner example --repo example/work --project 12 --issue 7
```

For project setup and ownership behavior, read
[GitHub Projects](references/github-projects.md). For the local JSON adapter,
read [Text file](references/text-file.md).

Sync reads status labels, closed state, blockers, parent and linked pull
requests from GitHub. It reports errors instead of guessing. It does not delete
items or change items that it did not create.

## Add a tool

Put one trusted Python file in `scripts/lifecycle/boards/`. Use a lowercase
name such as `pebble`, without an extension. Select it with `--source pebble`
to read or `--tool pebble` to write. Both default to GitHub unless you set
`HARNESS_BOARD` for the writer. No registry change is necessary.

- `read(args)` returns a list of `shared.Issue` values for `args.issue`.
  Map states to `shared.OPTIONS`. Supply open dependencies as `shared.Blocker`
  values and finished dependency numbers in `completed`. For report refresh,
  set `"source": "pebble"` in the project settings. The reader gets
  `args.settings` and can reuse `args.client` for the same source and account.
  Keep owner questions local. Reject unsafe exports before returning issues.
- `write(args, issues)` returns the number of changes. Repeat the same input
  without changing the board. Use `shared.issue_record(issue)` for the public
  fields. A writer can add options with `configure(parser)` and check settings
  with `enabled(args)` before the reader runs.

GitHub implements both operations. `text-file`, `azure` and `jira` implement
only `write`. A future reader must supply the same snapshot fields. See
`tests/src/fixtures/boards/pebble` in the harness source for a complete example.
