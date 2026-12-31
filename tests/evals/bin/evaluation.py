"""Plan evaluation evidence without launching a model."""

import argparse
import json


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    plan = parser.add_subparsers(required=True).add_parser("plan", allow_abbrev=False)
    plan.add_argument("change", choices=["link", "wording", "behavior"])
    plan.add_argument("--require-comparison", action="store_true")
    args = parser.parse_args()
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
