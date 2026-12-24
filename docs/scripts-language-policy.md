# Scripts language & structure policy

**Status:** policy of record for `scripts/`.
**Rationale:** [docs/archive/scripts-portfolio-review.md](archive/scripts-portfolio-review.md) (§2.5, P-6, P-7, P-8).

Choose the language by the job the script does. Keep lifecycle commands
and trace writers in Bash. Only the two trace analysis tools below are
candidates for a Python pilot. For a move or a new command, use the
[directory rules](#3-structure--shallow-responsibility-groups) even if the
language stays the same.

## 1. Stays bash — indefinitely

Keep these commands in Bash. The installer and lifecycle must not acquire
a Python dependency:

- **Lifecycle core:** `init.sh`, `start-issue.sh`, `finish-issue.sh`,
  `create-pr.sh`, `merge-pr.sh`, `review-gate.sh`, the sourced libs
  (`issue-lib.sh`, `reconcile-lib.sh`), the installer (`install-harness.sh`) and
  the scaffolder (`scaffold-language.sh`).
- **Trace emission:** `trace-lib.sh` and `log-handback.sh`.
- **Optional runtime adapter examples:** when present, their session-safety
  contract remains exit 0 with empty stdout on every path. Copilot deep
  analysis reads native records; see
  [the Copilot guide](github-copilot.md).

## 2. May become Python — trigger-based, never wholesale

Only the surviving trace-analytics surfaces are candidates:
`check-trace-consistency.sh` and the sourced `economics-report-lib.sh`.
Their data processing uses `jq` inside Bash. A long script alone does not
justify a rewrite. A migration must meet **all** of these conditions:

- **Behind the existing CLI contracts** — same args, same exit codes (0 / 1 / 2),
  same output files — with the current **bash test suite as the regression
  harness** (it must stay green against both the Python and the jq path).
- **Trigger-based:** only when a substantive trace-analytics feature makes the jq
  path the more expensive option. Do not migrate speculatively. See the gated
  pilot issue for the first candidate and its decision gate.
- **Staged:** pilot exactly one tool first (thin `.sh` dispatcher → Python when
  available, else today's jq path), evaluate the diff-size / review-effort win at
  the decision gate, and only then migrate the rest.

A future Python package for the analytics cluster would live at
**`scripts/trace_tools/`** (uv-managed, `uv run python -m ...`) so it gets a
home without moving any frozen path. Go / Rust were considered and rejected for
the analytics layer: the write-and-review loop matters more than single-binary
distribution, and the harness already carries a Python profile/instructions
ecosystem.

### Decision-gate history — issue #220 pilot, reverted by #272

The gated pilot (issue **#220**) migrated the first tool behind a
`scripts/trace_tools/` Python dispatcher. That tool was the cloud **export**
leg, which issue **#272** deleted outright after an L4 deletion review found it
had no in-loop gate or recurring human consumer. With the export leg removed,
the pilot's Python package (`scripts/trace_tools/`) was deleted with it, so
**no Python analytics package currently ships** — the trigger-based §2 rule
above stands unexercised again, and jq remains the always-available path for
every surviving analytics tool. Any future migration must re-open the decision
gate on its own trigger, not inherit the reverted pilot's verdict.

## 3. Structure — shallow responsibility groups

- **Split `review-gate.sh` when adding the next gate**, not before. Keep
  `review-gate.sh` as the dispatcher and put the gates in `review-gate.d/`.
  Preserve shared approval state and trap handling.
- **Separate commands from sourced libraries.** The adopter-discoverability
  migration (#472) uses shallow `lifecycle`, `validation`, `install`, `trace`,
  `maintenance` and `lib` categories where responsibilities justify them.
  The current stage puts shared libraries in `scripts/lib/` and validation
  commands in `scripts/validation/`, with matching validation sensors under
  `tests/scripts/validation/`. Libraries are sourced dependencies, not ordinary
  commands, and have no duplicate flat wrappers. `scripts/run-sensors.sh` is
  an intentional public compatibility entrypoint; other validation tools use
  their canonical paths. Preflight, startup, issue status, PR publication, merge and closeout live in `scripts/lifecycle/`
  behind public `scripts/init.sh`, `scripts/start-issue.sh`, `scripts/issue-status.sh`, `scripts/create-pr.sh`,
  `scripts/merge-pr.sh` and `scripts/finish-issue.sh` entrypoints,
  with their sensors in `tests/scripts/lifecycle/`.
  The installer and scaffolder live in `scripts/install/`, with sensors in `tests/scripts/install/`,
  behind `scripts/install-harness.sh` and `scripts/scaffold-language.sh`. The CI tool installer
  also lives in `scripts/install/`, behind `scripts/install-ci-tool.sh`. Explicit manifests and the tombstone
  ledger remain at their existing `scripts/install-harness.*` data paths.
  The consistency checker lives in `scripts/trace/` with its directly owned
  sensors in `tests/scripts/trace/`; documented public
  `scripts/check-trace-consistency.sh` remains a thin compatibility entrypoint.
  The writer and Action Log renderer also live in `scripts/trace/`, behind
  documented public `scripts/log-handback.sh` and `scripts/render-action-log.sh`
  entrypoints. Their directly owned sensors live in `tests/scripts/trace/`.
  Source-only audit sweep lives in `scripts/maintenance/`, with its sensor in
  `tests/scripts/maintenance/`, without a flat wrapper. The source-only tombstone
  checker and its owned history/exclusion/workflow sensors use the same categories
  without a flat wrapper. Source-only version synchronization and its release
  sensors also use these categories; PSR calls the canonical command directly,
  preserving caller cwd rather than anchoring version writes to the script.
  The optional container launcher lives in `scripts/fleet/`, behind public
  `scripts/fleet.sh`, with its sensor in `tests/scripts/fleet/`.
  `layout_moves` in `docs/harness-contract.yml`
  records exact old-to-new identities as each stage lands.
- **Preserve contracts during relocation.** Keep only intentional documented
  public entrypoints as thin compatibility scripts, not one wrapper per internal
  tool. Update callers, explicit installer manifests, ownership-safe upgrades,
  fixtures, current guidance and schema/contract references with each move.
  Recursive discovery must preserve every sensor identity exactly once and
  reject nested failures. The portfolio's earlier flat-layout recommendation
  remains historical rationale, not a conflicting active requirement.
- **Keep commands independent.** Agents, documentation and CI must be able
  to invoke and test each command directly. Do not add a unified `harness` CLI.

---

For the full analysis, line counts, and the staged Phase 0 / Phase 1 / Phase 2
plan behind these decisions, see
[docs/archive/scripts-portfolio-review.md](archive/scripts-portfolio-review.md).
