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
           "actions": {"7": "Choose the print size"}},
  "Routes": {"file": "routes.json", "names": {"7": "Save a route"}}
}
```

Give each issue a short outcome name and each blocked issue an exact owner
action. Missing names fall back to marked titles. From the repository root:

```sh
python3 scripts/lifecycle/status_report /path/to/projects.json --watch
```

Open `status.html` beside the configuration. Use `status.mmd` in a Mermaid
code block only if the audience can see all the project data. The command
checks local files every 30 seconds. The page reloads every 30 seconds.
Update the snapshots separately with `sync`; the report never contacts a
board. Omit `--watch` to generate both files once.
