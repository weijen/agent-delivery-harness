# Azure Boards preview

Off by default, **not verified with a real Azure DevOps project**. Only
simulated Agile and Scrum responses have been tested. Use the
[Azure DevOps skill](../../azure-devops/SKILL.md) for access and write
authority and the [project status rules](../SKILL.md#before-sync) for source privacy.

## Preview and confirm

From the repository root, use an existing Azure DevOps Services project.
Set `ADO_ORGANIZATION` to its HTTPS organization URL on `dev.azure.com`
without a trailing slash. Supply `ADO_TOKEN` through the approved environment
as a short-lived [Entra bearer token](https://learn.microsoft.com/en-us/azure/devops/cli/entra-tokens?view=azure-devops).
Use the exact project and work item type names. Include each parent and open
blocker unless already synced. The command never exports extra issues.
Before using `--allow-private-repo`, obtain approval for the source and
every linked private repository, including cross-repository PRs.

```bash
board=(python3 scripts/lifecycle/azure_boards sync --repo "$REPO"
  --project "$PROJECT" --type "$ITEM_TYPE" --issue 39 --issue 40 --issue 41)
"${board[@]}"
```

The first run stops with the available states and a proposal. A person must
review all five values, fill blanks and supply the confirmed JSON. Example
for an Agile User Story, **not a default**:

```bash
"${board[@]}" --confirm-map '{"To do":"New","In progress":"Active","In review":"Resolved","Blocked":"Active","Done":"Closed"}'
```

This saves the mapping locally and previews changes. The title prefix keeps
statuses distinct when they share a state. Repeat the first command to
preview again. An unmapped current state or missing configured state stops
sync. Review the workflow before confirming a revised map.

Use one writer and one persistent `--state-dir` per organization, project,
type and repository (default `.copilot-tracking/project-status`). Protect
`azure-boards.json`: it records the mapping and IDs of created items.
Sync reads the project inventory, never adopts an existing issue link and
only replaces a missing item after checking the recycle bin. If a create
outcome is uncertain, stop. Have the owner reconcile the pending URL with
the project and restore the verified ID in `items` if created before clearing
`pending`. Do not discard the file or retry blindly.

## Future owner-authorized temporary project test

Use a dedicated temporary project and synthetic source issues. Adjust the
example numbers to include all five statuses, a child with a parent, an
open blocker and a linked PR. Complete the preview above first.

1. Check project access, process template, work item type, initial state,
   allowed transitions, state names and required fields. The initial state
   must be mapped. Do not bypass process rules.
2. Only with write approval, run `"${board[@]}" --apply --format json`.
   Compare `items` to the actual board: one item per issue, correct title,
   backlink, To do, In progress, In review, Blocked and Done. Check the
   Predecessor (blocked by), Parent and PR links and their direction.
3. Repeat for zero changes. Move a test item and remove another in the
   temporary project with permission. Preview, apply and check repair,
   preservation of unrelated items and removal of resolved dependencies.
   Check that denied access, timeout and unknown states report an error.
   Do not claim verification until this real checklist passes.

Microsoft REST 7.1 references:
[states](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-item-type-states/list?view=azure-devops-rest-7.1),
[initial state](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-items/get-work-item-template?view=azure-devops-rest-7.1),
[query](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/wiql/query-by-wiql?view=azure-devops-rest-7.1),
[batch read](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-items/get-work-items-batch?view=azure-devops-rest-7.1),
[create](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-items/create?view=azure-devops-rest-7.1),
[update](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-items/update?view=azure-devops-rest-7.1),
[link types](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/work-item-relation-types/list?view=azure-devops-rest-7.1)
and [recycle bin](https://learn.microsoft.com/en-us/rest/api/azure/devops/wit/recyclebin/get?view=azure-devops-rest-7.1).
