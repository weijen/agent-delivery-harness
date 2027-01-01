"""Account for one explicitly approved evaluation cap. Never launch a provider."""

import argparse
import json
import re
import sqlite3
import sys
from contextlib import closing
from pathlib import Path

SCALE: int = 1_000_000


def microdollars(text: str) -> int:
    if not re.fullmatch(r"[0-9]{1,12}(?:\.[0-9]{1,6})?", text):
        raise argparse.ArgumentTypeError(
            "expected nonnegative USD with up to six decimal places"
        )
    dollars, _, fraction = text.partition(".")
    return int(dollars) * SCALE + int(fraction.ljust(6, "0"))


def usd(amount: int) -> str:
    return f"{amount // SCALE}.{amount % SCALE:06d}"


def identifier(text: str) -> str:
    if not re.fullmatch(r"[A-Za-z0-9._-]+", text):
        raise argparse.ArgumentTypeError("expected a stable nonempty identifier")
    return text


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("ledger", type=Path)
    commands = parser.add_subparsers(dest="command", required=True)
    init = commands.add_parser("init")
    init.add_argument("cap", type=microdollars)
    init.add_argument("settled", type=microdollars)
    reserve = commands.add_parser("reserve", allow_abbrev=False)
    reserve.add_argument("stream", type=identifier)
    reserve.add_argument("attempt", type=identifier)
    reserve.add_argument("--provider-bound", required=True, type=microdollars)
    settle = commands.add_parser("settle")
    settle.add_argument("attempt", type=identifier)
    settle.add_argument("actual", type=microdollars)
    settle.add_argument("outcome", choices=["completed", "failed"])
    commands.add_parser("status")
    return parser.parse_args()


def transact(db: sqlite3.Connection, args: argparse.Namespace) -> dict[str, object]:
    # Take the writer lock before reading the balance, including on a resumed run.
    db.execute("BEGIN IMMEDIATE")
    if args.command == "init":
        db.execute(
            "CREATE TABLE budget (cap INTEGER NOT NULL, opening INTEGER NOT NULL)"
        )
        db.execute("INSERT INTO budget VALUES (?, ?)", (args.cap, args.settled))
        db.execute("""CREATE TABLE attempts (
            attempt TEXT PRIMARY KEY, stream TEXT NOT NULL, maximum INTEGER NOT NULL,
            actual INTEGER, outcome TEXT)""")
        return {"status": "initialized", "cap_usd": usd(args.cap)}

    if args.command == "settle":
        row = db.execute(
            """UPDATE attempts SET actual=?, outcome=? WHERE attempt=? AND actual IS NULL
               RETURNING maximum""",
            (args.actual, args.outcome, args.attempt),
        ).fetchone()
        if row is None:
            raise ValueError("unknown or already settled attempt")
        return {
            "status": "overrun" if args.actual > row[0] else "settled",
            "attempt": args.attempt,
            "actual_usd": usd(args.actual),
            "outcome": args.outcome,
        }

    [(cap, settled)] = db.execute("SELECT cap, opening FROM budget")
    outstanding = 0
    attempts = []
    overrun = False
    for attempt, stream, maximum, actual, outcome in db.execute(
        "SELECT attempt, stream, maximum, actual, outcome FROM attempts ORDER BY rowid"
    ):
        if actual is None:
            outstanding += maximum
            if args.command == "reserve":
                raise ValueError(
                    "reconcile the previous attempt before reserving another"
                )
        else:
            settled += actual
            overrun |= actual > maximum
        attempts.append(
            {
                "attempt": attempt,
                "stream": stream,
                "maximum_usd": usd(maximum),
                "actual_usd": None if actual is None else usd(actual),
                "outcome": outcome,
            }
        )
    if args.command == "status":
        return {
            "cap_usd": usd(cap),
            "settled_usd": usd(settled),
            "outstanding_usd": usd(outstanding),
            "overrun": overrun,
            "attempts": attempts,
        }
    if overrun or settled + outstanding + args.provider_bound > cap:
        raise ValueError("prior bound violated or insufficient remaining cap")
    db.execute(
        "INSERT INTO attempts (attempt, stream, maximum) VALUES (?, ?, ?)",
        (args.attempt, args.stream, args.provider_bound),
    )
    return {
        "status": "reserved",
        "attempt": args.attempt,
        "maximum_usd": usd(args.provider_bound),
    }


def main() -> None:
    args = parse_args()
    try:
        if args.command == "init":
            if args.settled > args.cap:
                raise ValueError("opening spend exceeds cap")
            args.ledger.touch(mode=0o600, exist_ok=False)
        uri = args.ledger.resolve().as_uri() + "?mode=rw"
        with closing(sqlite3.connect(uri, uri=True)) as db, db:
            result = transact(db, args)
    except (OSError, sqlite3.Error, ValueError) as error:
        sys.exit(f"blocked: {error}")
    print(json.dumps(result))
    if result.get("status") == "overrun":
        sys.exit("blocked: actual charge exceeded provider bound; ledger frozen")


if __name__ == "__main__":
    main()
