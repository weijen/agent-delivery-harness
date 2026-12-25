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

`FLEET_BOARD` remains a supported project-number setting. If no project number
is configured, the command reports that it made no changes.
