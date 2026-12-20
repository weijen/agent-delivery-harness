# Tech Debt Tracker

Record accepted work here only when the owner agrees to defer it. An
optional review suggestion does not need an entry. A required fix still
blocks approval; listing it here does not resolve it.

Give each entry an ID, origin, severity, finding and a condition for closing
it. When that condition is met, move the row to **Resolved** and cite the
evidence. Keep historical severity labels as recorded.

This is project-owned state, created on first need. The harness installer does
not distribute this repository's findings or overwrite an adopter's tracker.

## Active

No active findings are currently recorded.

## Resolved

| ID | Origin | Severity | Finding | Clearing condition |
|----|--------|----------|---------|--------------------|
| TD-001 | #243 code-review (verify gate) | Minor | The former hook-liveness warning preceded linked-worktree refusal in `scripts/start-issue.sh`. | Resolved by hook retirement (#305); the warning mechanism no longer exists. Reconciled 2026-09-19 in #468, not by restoring or reordering the retired hook. |
