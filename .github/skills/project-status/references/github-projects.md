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

On a temporary private board with one issue and one blocker, GitHub's
`rateLimit.remaining` fell by **252 points on the first sync** and **234 on
an unchanged sync**. The full test, including repairs and cleanup, used
1,194 points by the same measure. These are shared-account observations:
they include the measurement queries and can include other clients. An
unchanged board avoids writes, not reads. Check the remaining quota before
running a large sync or repeating the live test:

```sh
gh api graphql -f query='query { rateLimit { remaining resetAt } }'
```
