# Text-file translator

Use the local adapter to check the shared status contract without writing to a
project service:

```sh
python3 scripts/lifecycle/project_status sync --tool text-file \
  --repo example/work --file status.json --issue 7
```

The file is JSON. It has a `managed_by` marker and an `items` array. Each item
contains the issue number, title and URL, written status, blocker numbers,
parent URL and pull-request URL. Repeating a sync with unchanged GitHub data
does not rewrite the file.

The adapter refuses to replace an existing file without its ownership marker.
Keep the file local when it contains private issue or project data.
