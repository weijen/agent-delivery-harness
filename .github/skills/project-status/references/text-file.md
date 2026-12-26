# Text-file translator

Use the local adapter to check the shared status contract without writing to a
project service:

```sh
python3 scripts/lifecycle/project_status sync --tool text-file \
  --repo example/work --file status.json --issue 7
```

The file is JSON. It has a `managed_by` marker and an `items` array. Each item
contains the issue number, title and URL, written status, blocker numbers,
parent URL and pull-request URL. `waits_for` lists open blockers. When a
prerequisite closes, `completed_prerequisites` keeps its number for the
diagram. Sync older snapshots again to recover these links.
Repeating a sync with unchanged GitHub data
does not rewrite the file.

The adapter refuses to replace an existing file without its ownership marker.
Keep the file local when it contains private issue or project data.

## Local report

Keep one snapshot per project in a private directory outside version control.
Include each prerequisite in the same snapshot: blocker numbers are local to
that project. Save `projects.json` beside the snapshots, for example:

```json
{
  "Maps": {"file": "status.json", "names": {"7": "Print a map"},
           "fleet": "../maps/.copilot-tracking/fleet"},
  "Routes": {"file": "routes.json", "names": {"7": "Save a route"}}
}
```

`names` overrides a line such as `Short name: Print routes` in the issue
description. If neither is present, the box shows up to two lines of the
issue title. Refresh older snapshots to pick up short names.
For process workers, set `fleet` to the fleet directory in the
project's main checkout. Relative paths start at `projects.json`. A running
session can show **Being built** before the `status:in-progress` label arrives.
The detail below the map separates the issue stage from local process activity.
For example, **In review** with **Review interrupted** means the coordinator
must investigate; it does not mean a reviewer is still working. The page reads
the launcher's private activity file every ten seconds without polling GitHub
more often. Missing review signals and stale observations show as unknown.
Activity is not a verdict and is not sent to a board.

Each frame ends with its parent or batch. Finished parts stay green until the
whole group is done. Open **finished** below the map for links to past work.
When all parts are done and the parent is idle and unblocked, **Can start**
lists unchecked tasks under `## Acceptance criteria` in the issue description.

For a blocked issue, **Needs you** shows the snapshot's `owner_question`.
Put the question on its own line ending in `?`. The reader checks the newest
comments first, then the issue description. A dependency alone is a wait,
not a question. For older snapshots without a question, you can still set
`"actions": {"7": "Which print size?"}` in the project configuration.

From the repository root:

```sh
python3 scripts/lifecycle/status_report /path/to/projects.json --watch
```

Keep `projects.json` outside the tool directory (`scripts/lifecycle`).
Open `status.html` beside the configuration. Use `status.mmd` in a Mermaid
code block only if the audience can see all the project data. The page reloads
every 30 seconds. Omit `--watch` to generate both files once. With only `file`
entries, the command checks local files every 30 seconds. Update those
snapshots separately with `sync`.

### Read issues directly from GitHub

To update the snapshots and page together, use the same command with this
form of `projects.json`. Sign in to GitHub CLI for each account first.
Use login names, never tokens. Keep the configuration and output private.

```json
{
  "Maps": {"file": "maps.json", "repo": "example/maps",
           "account": "map-reader", "issues": [7]},
  "Routes": {"file": "routes.json", "repo": "example/routes",
             "account": "route-reader", "issues": [12, 15]}
}
```

List the issue numbers to show in `issues`. For a parent or batch, the
command also follows its GitHub sub-issues. Use one repository per project.
Include any prerequisites outside the group in `issues` to show their boxes.
Each project needs a separate snapshot file. An open issue without a status
label starts as **To do**.

The command checks GitHub every 75 seconds. It uses conditional REST requests
and keeps credentials and cached responses in memory. It does not contact a
project board. If GitHub stops responding or fewer than 100 requests remain,
the page shows the age of the last successful snapshot or says that no data
is available. Leave the command running to retry after the outage or rate
limit reset. Press Ctrl+C to stop.
