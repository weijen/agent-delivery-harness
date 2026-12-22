---
agent: agent
description: 'Run the local audit driver and report actionable findings and incomplete audits.'
---

# Audit Sweep

Run a report-only audit in the harness source checkout. The driver is not installed
in adopter projects; if it is absent, report that limitation rather than recreating it.

Scope (space-separated audit skill names; blank selects all discovered audits):
**${input:scope:Optional audit skills, e.g. find-duplicates sync-docs}**

Steps:

1. Treat scope as skill names, not shell syntax or flags. From the repository root,
   run `./scripts/maintenance/audit-sweep.sh --dry-run` with those names as separate
   arguments. If it fails, report its diagnostic and stop; a dry run does not create
   reports.
2. Run the same selection without `--dry-run`. The driver owns the fresh,
   report-only audit sessions; do not run additional audits or remediate findings.
   This also overrides `sync-docs`' usual edit mode.
3. Check the command's exit status and the output artifacts before reporting:
   - If a child report is marked `FAILED to complete`, identify that child and link
     to its report and the index when available. Treat its findings as partial;
     never call the sweep clean.
   - If reports exist without an index, report the consolidation failure and link
     the available reports.
   - If the driver fails with no index and no child reports, report a discovery or
     setup failure from the diagnostic. Do not call it a child-audit failure or
     claim that an audit ran.
   - If the index lists incomplete reports, report them first and do not describe
     the sweep as clean, even when the driver exits 0.
   - Claim a completed clean sweep only when the driver exits 0, its index and
     selected child reports are available, and the index lists no incomplete
     reports.
4. Read the printed `index.md` and report: incomplete audits first, then confirmed
   **Fix now** findings (skill, severity, file), counts of **Plan first** /
   **Defer-accept** findings, and the index path. Distinguish partial findings from
   a completed clean audit.

The driver writes gitignored local reports under `logs/audit/<UTC-timestamp>/`
(or `AUDIT_LOG_ROOT` when set); source edits and committing reports are out of scope.
