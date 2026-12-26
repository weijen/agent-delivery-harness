# Preview GitHub issues in Jira Cloud

**Jira is not verified with a real Jira project.** Only simulations have run.
The separate command is off by default. Neither the fleet launcher nor a
label change enables Jira. GitHub remains the source of truth.

## Future test in an owner-authorized temporary project

Use an existing temporary project with synthetic issues. Confirm the approved
site and readers. Load `JIRA_HOST` (the site name ending in `.atlassian.net`,
without a scheme), `JIRA_EMAIL` and `JIRA_API_TOKEN` from the local secret store.
Do not put credentials in commands or files. Use the repository's GitHub identity.
Private sources need explicit owner approval and `--allow-private-repo`.
For a linked PR in another private repository, get separate approval and add
`--allow-private-pr-repo OWNER/REPO` for that repository.

From the repository root, substitute the source, project key and a sample issue
of the required type in its initial state. The sample is read only.

```sh
python3 scripts/lifecycle/project_status_jira sync \
  --repo example/project --project EX --sample EX-1 --issue 41
```

1. **Access and project type:** Check browse, create, edit, transition and
   link permissions, visibility of all test issues, and the project's hierarchy.
   Confirm the sample issue type and required fields. The command supplies
   project, type, summary, links in the description and an optional parent.
   Use a workflow with defaults for other required fields.
2. **Workflow:** Leave `JIRA_WORKFLOW` unset to list the current state and
   transition destinations. This stops without writing. Have a person confirm
   five distinct destinations. Save that mapping in the local environment, e.g.:

   ```sh
   export JIRA_WORKFLOW='{"To do":"Queue","In progress":"Active","In review":"Checking","Blocked":"Waiting","Done":"Released"}'
   ```

3. **Preview and apply:** Repeat the command. Check the proposed changes.
   The first successful run for a source, sample and mapping is a dry run
   even with `--apply`. Only after approval, repeat with `--apply`. Keep
   `.copilot-tracking/project-status` private and persistent. Run one writer
   per target. A missing record cannot prove ownership; do not reset this
   directory to recover from a failure.
4. **Relationships:** Sync the parent and open blockers first, using a sample
   of the appropriate type for each. Then sync the child. Check its parent,
   “is blocked by” direction, title, GitHub and PR links. Close a blocker and
   check that only the managed link disappears. No issue is deleted.
5. **Statuses:** Repeat for To do, In progress, In review, Blocked and Done.
   Check that an unavailable direct transition stops with an error. Move a
   managed status and check repair. Remove a test card and check recreation.
   Rerun unchanged with `--apply` and expect zero changes. Check that unrelated
   cards and fields remain intact. Test denied access and a timeout safely.

If a request fails, check access and the last change before retrying. Jira
can hide issues with a 404, which the command treats as a missing card.
Do not claim verification until the real run and all checks pass.

### Run the shared checks on the temporary project

Use the harness source checkout and five public synthetic issues in the
status order below. Give each a synced parent, one synced open blocker and
a linked PR. Preview each issue first with the same sample. Substitute the
approved host, project, sample, repository and numbers. **This writes to Jira.**
After owner approval, run in Bash:

```bash
export JIRA_TEMPORARY_PROJECT="$JIRA_HOST/EX"
statuses=("To do" "In progress" "In review" "Blocked" "Done")
for i in 0 1 2 3 4; do
  uv run python tests/src/verify_jira.py "${statuses[i]}" sync \
    --repo example/project --project EX --sample EX-1 --issue "$((41+i))" \
    --format json --apply || break
done
```

Expect five passes. Each case reads the saved card, checks the shared fields
and relationships, then checks that the second sync makes no changes.
Complete the manual checks above as well.

Jira Cloud REST v3: [issues, parent and transitions](https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issues/),
[issue links](https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issue-links/),
[link direction](https://developer.atlassian.com/cloud/jira/platform/issue-linking-model/).
