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
