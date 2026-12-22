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
   - If the driver exits 1 and writes `index.md`, identify each child report marked
     `FAILED to complete` and link to that report and the index. Treat its findings
     as partial; never call the sweep clean.
   - If the driver fails without an index and child reports, report a discovery or
     setup failure from the diagnostic. Do not call it a child-audit failure or
     claim that an audit ran.
   - Claim a completed clean sweep only when the driver exits 0 and its index and
     selected child reports are available.
4. Read the printed `index.md` and report: incomplete audits first, then confirmed
   **Fix now** findings (skill, severity, file), counts of **Plan first** /
   **Defer-accept** findings, and the index path. Distinguish partial findings from
   a completed clean audit.

The driver writes gitignored local reports under `logs/audit/<UTC-timestamp>/`
(or `AUDIT_LOG_ROOT` when set); source edits and committing reports are out of scope.
