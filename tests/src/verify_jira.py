"""Owner-authorized temporary Jira contract case. Never collected by pytest."""

import json
import os
import runpy
import sys
from contextlib import redirect_stdout
from io import StringIO

from jira_fixture import SCRIPT, STATES, jira_observation
from project_status_fixture import assert_card


def verify() -> None:
    print("Jira: not verified with a real Jira project.", file=sys.stderr)
    if not __debug__ or len(sys.argv) < 2 or sys.argv[1] not in STATES:
        sys.exit("Specify the expected harness status and enable assertions.")
    status = sys.argv.pop(1)
    module = runpy.run_path(str(SCRIPT.with_name("project_status")))["core"]
    parser = module["build_parser"]()
    parser.add_argument("--sample", required=True)
    parser.add_argument("--apply", action="store_true", required=True)
    args = parser.parse_args()
    target = f"{os.environ.get('JIRA_HOST')}/{args.project}"
    if os.getenv("JIRA_TEMPORARY_PROJECT") != target:
        sys.exit("Set JIRA_TEMPORARY_PROJECT only for the authorized temporary target.")
    if len(args.issue) != 1 or args.format != "json" or args.allow_private_repo:
        sys.exit("Use one public test issue and --format json.")
    translator = module["adapter"]("jira").JiraTranslator
    if not translator(args).apply:
        sys.exit("Preview this configuration before verification.")

    for attempt in range(2):
        output = StringIO()
        with redirect_stdout(output):
            runpy.run_path(str(SCRIPT), run_name="__main__")
        result = json.loads(output.getvalue())
        if attempt:
            assert result["changed"] == 0, "Repeated sync was not idempotent"
        expected = result["items"][0]
        assert expected["status"] == status
        assert expected["parent"] and expected["waits_for"] and expected["pull_request"]
        jira = translator(args)
        urls = {value: url for url, value in jira.items.items()}
        fields = jira.read(jira.items[expected["url"]])
        assert_card(jira_observation(fields, jira.mapping, urls), expected)
    print(f"Passed temporary Jira case: {status}")


if __name__ == "__main__":
    verify()
