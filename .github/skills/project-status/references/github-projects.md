# GitHub Projects translator

Use the board number with the repository that owns the issues:

```sh
python3 scripts/lifecycle/project_status sync --tool github \
  --owner example --repo example/work --project 12 --issue 7 --issue 8
```

The translator creates its required fields only when they do not already exist.
If a field exists without an ownership record, it stops rather than adopting or
changing that field. Its local ownership record is stored under
`.copilot-tracking/project-status/`.

Each managed item has the issue title and link, status, blockers, parent and
linked pull request. Status comes from the `status:` label or a closed issue.
The translator changes only its own fields and items. It never deletes an item
or copies issue bodies, comments or assignees.

Set `FLEET_BOARD` to the project number for automatic updates from the launcher
and `issue-status.sh`. Without it, neither command contacts Projects. Use a
fresh board for migration: the sync does not take over existing cards. Group
the view by `Harness status`. Run manual sync from the main checkout to share
the ownership record. For a private repository, use manual sync with explicit
approval instead. A board outage does not stop issue delivery.

## GraphQL budget

Sync reads all fields and items, even when it makes no changes. It requests
field names, IDs and options separately because `gh project field-list` also
requests up to 100 items and their field values. Sync uses the board's item
count to size the item request and checks the result before it edits cards.

On a temporary private board with one issue and one blocker, the complete
test, including repairs and cleanup, showed a **35-point drop** in GraphQL
`rateLimit.remaining`. The earlier test showed a 1,194-point drop in a
different rate window (252 for setup and 234 for an unchanged sync).

The REST `rate_limit` GraphQL counter gave these separate observations:

| Measurement | First sync | Status repair | Restore card | Unchanged sync | Whole test |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before | 117 | 104 | 7 | 103 | 430 |
| After, same window | 16 | 1 | Not reached | Not reached | Incomplete |
| After, next window | 14 | 2 | 7 | 3 | 38 |

The first comparison stopped when the card count lagged behind deletion.
Sync now retries that read twice and rejects a list that stays incomplete.
These are shared quota changes, not exact costs. The counters can have
different reset times, miss requests or include other clients. Do not add
them together.

Use recorded responses for development. Run the live test only with approval
and sufficient quota, on a new temporary private board. Check the remaining
quota and reset time before each run:

```sh
gh api graphql -f query='query { rateLimit { remaining resetAt } }'
```

## Run the live board test

From the harness source checkout, select an **approved private test repository**
with invented data only. The account needs repository admin access, Issues
and Projects. Prepare the `batch`, `status:todo` and `status:in-progress`
labels. Do not use a production repository.

```sh
export PROJECT_STATUS_REPOSITORY=example/private-trials
export PROJECT_STATUS_E2E=1
tests/scripts/test_project_status_github_e2e.sh github
```

The test creates five marked issues and a private board. It checks card
repair, both children, a batch, a separate issue and the two-minute update.
GitHub rejects circular dependencies. The test checks the loop report on a
local copy of the snapshot with one real dependency and one invented reverse
dependency. It deletes the board and its own issues. If GitHub refuses
issue deletion, it closes the matching issue and reports why. It never deletes
the repository. Unset `PROJECT_STATUS_E2E` after the test.

**Azure Boards and Jira are not verified with real projects.** The same
command accepts `azure` or `jira` instead of `github`. This exports the private
test issues and creates and deletes cards. Obtain explicit approval for the
export, the workflow mapping, preview and writes, and deletion first. Use a
dedicated temporary project. Set `PROJECT_STATUS_PROJECT` to its name or key.

- For [Azure Boards](azure-boards.md), set the documented credentials,
  `PROJECT_STATUS_TYPE` and `PROJECT_STATUS_CONFIRMED_MAP` (approved JSON).
  Set `PROJECT_STATUS_TEMPORARY_PROJECT="$ADO_ORGANIZATION/$PROJECT_STATUS_PROJECT"`.
- For [Jira](jira.md), set the documented credentials and `JIRA_WORKFLOW`.
  Set `PROJECT_STATUS_SAMPLE` and `PROJECT_STATUS_CHILD_SAMPLE` to initial
  issue keys with compatible parent and child types. Set
  `PROJECT_STATUS_TEMPORARY_PROJECT="$JIRA_HOST/$PROJECT_STATUS_PROJECT"`.

Export these settings before you run the command. The test reads the saved
cards before cleanup. If a write has an unknown outcome, check the temporary
project for the run marker before you retry.
