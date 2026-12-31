"""Plan evidence or replay a synthetic link repair without launching a model."""

import argparse
import json
import re
from pathlib import Path
from tempfile import TemporaryDirectory

SETUP: dict[str, object] = {
    "task": "Repair the guide link in README.md.",
    "model": "offline-replay",
    "tools": {"view": True, "replace": True, "check": True},
    "permissions": "fixture-only",
    "options": [],
}


def unique_fields(fields: list[tuple[str, object]]) -> dict[str, object]:
    if len(dict(fields)) != len(fields):
        raise ValueError("duplicate report field")
    return dict(fields)


def replay(arm: str, actions: object) -> dict[str, object]:
    match actions:
        case ["view", str(edit), "check"] if re.fullmatch(r"replace:[a-z-]+\.md", edit):
            target = edit.removeprefix("replace:")
        case _:
            raise ValueError(
                f"{arm}: expected view, one local Markdown replacement and check"
            )

    with TemporaryDirectory() as directory:
        root = Path(directory)
        readme = root / "README.md"
        readme.write_text("[Guide](old.md)\n")
        (root / "guide.md").write_text("# Guide\n")
        original = readme.read_text()
        readme.write_text(original.replace("old.md", target))
        fixed = (
            readme.read_text() == "[Guide](guide.md)\n" and (root / target).is_file()
        )
    return {
        "arm": arm,
        "setup": SETUP,
        "actions": actions,
        "result": "fixed" if fixed else "broken",
        "actual_usd": "0",
    }


def compare(path: Path) -> None:
    attempts: list[dict[str, object]] = []
    report: dict[str, object] = {"mode": "offline", "attempts": attempts}
    arms = ("baseline", "candidate")
    try:
        pair = json.loads(path.read_text(), object_pairs_hook=unique_fields)
        if not isinstance(pair, dict) or set(pair) != set(arms):
            raise ValueError("expected exactly baseline and candidate")
        for arm in arms:
            trial = pair[arm]
            if not isinstance(trial, dict) or trial.keys() - {
                "setup",
                "actions",
                "result",
            }:
                raise ValueError(f"{arm}: invalid trial fields")
            # JSON distinguishes enabled tools from numeric lookalikes such as 1.
            if json.dumps(trial.get("setup"), sort_keys=True) != json.dumps(
                SETUP, sort_keys=True
            ):
                raise ValueError(
                    f"{arm}: unsupported setup or unavailable required tool"
                )
        for arm in arms:
            attempt = replay(arm, pair[arm].get("actions"))
            attempts.append(attempt)
            if pair[arm].get("result") != attempt["result"]:
                raise ValueError(f"{arm}: missing or contradictory result")
    except (ValueError, OSError) as error:
        print(json.dumps({**report, "status": "invalid", "error": str(error)}))
        raise SystemExit(1) from error
    print(
        json.dumps(
            {
                **report,
                "status": "usable",
                "changed": attempts[0]["result"] != attempts[1]["result"],
            }
        )
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("compare", allow_abbrev=False).add_argument("pair", type=Path)
    plan = commands.add_parser("plan", allow_abbrev=False)
    plan.add_argument("change", choices=["link", "wording", "behavior"])
    plan.add_argument("--require-comparison", action="store_true")
    args = parser.parse_args()
    if args.command == "compare":
        compare(args.pair)
        return
    checks = ["regression", "runtime"] if args.change == "behavior" else [args.change]
    if args.require_comparison:
        checks.append("live-comparison")
    print(
        json.dumps(
            {
                "checks": checks,
                "status": "blocked" if args.require_comparison else "planned",
            }
        )
    )
    if args.require_comparison:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
