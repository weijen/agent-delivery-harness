#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fail() { printf 'sensor-dispositions: %s\n' "$*" >&2; exit 1; }
FIX="$TMP/repo"
mkdir -p "$FIX/tests/scripts"
cat >"$FIX/tests/scripts/test_routine.sh" <<'SH'
#!/usr/bin/env bash
# harness-sensor-depends: scripts/lib/runtime.sh
:
SH
for disposition in relevant upgrade maintenance; do
	cat >"$FIX/tests/scripts/test_${disposition}.sh" <<SH
#!/usr/bin/env bash
# harness-sensor-trigger: ${disposition}
# harness-sensor-depends: scripts/${disposition}.sh scripts/lib/shared.sh fixtures/${disposition}/* docs/active.yml
:
SH
done
cat >"$FIX/tests/scripts/test_boundary.sh" <<'SH'
#!/usr/bin/env bash
# harness-sensor-stage: boundary
# harness-sensor-trigger: upgrade
# harness-sensor-depends: scripts/upgrade.sh
:
SH
resolve() {
	"$ROOT/scripts/validation/affected-sensors.sh" --repo-root "$FIX" "$@"
}
expect() {
	local wanted="$1"; shift
	resolve "$@" >"$TMP/actual" 2>"$TMP/error" \
		|| { cat "$TMP/error" >&2; fail "valid disposition selection failed"; }
	printf '%s\n' "$wanted" | sed '/^$/d' | LC_ALL=C sort >"$TMP/expected"
	cmp -s "$TMP/expected" "$TMP/actual" \
		|| { cat "$TMP/actual" >&2; fail "unexpected set for $*"; }
}
routine=tests/scripts/test_routine.sh
relevant=tests/scripts/test_relevant.sh
upgrade=tests/scripts/test_upgrade.sh
maintenance=tests/scripts/test_maintenance.sh
boundary=tests/scripts/test_boundary.sh

expect "$routine" --gate pre-pr unrelated.md
expect "$routine"$'\n'"$relevant" --gate pre-pr scripts/relevant.sh
expect "$routine"$'\n'"$maintenance" --gate pre-pr fixtures/maintenance/input.json
expect "$routine"$'\n'"$upgrade"$'\n'"$boundary" --gate pre-pr scripts/upgrade.sh
expect "$routine"$'\n'"$relevant"$'\n'"$upgrade"$'\n'"$maintenance" --gate pre-pr scripts/lib/shared.sh
expect "$upgrade"$'\n'"$boundary" --gate release
expect "$maintenance" --gate maintenance
expect "$routine" scripts/lib/runtime.sh
expect "$relevant" --declared "$relevant" unrelated.md
expect "$upgrade" scripts/upgrade.sh
expect "$maintenance" tests/scripts/test_maintenance.sh
expect "$routine"$'\n'"$relevant"$'\n'"$upgrade"$'\n'"$maintenance"$'\n'"$boundary" --list

# Common prose basenames cannot accidentally trigger an entire maintenance group.
printf '# README.md\n' >>"$FIX/tests/scripts/test_maintenance.sh"
expect "$routine" --gate pre-pr docs/README.md

reject() {
	local diagnostic="$1"; shift
	local status=0
	resolve "$@" >"$TMP/actual" 2>"$TMP/error" || status=$?
	[ "$status" = 2 ] || fail "invalid selection did not fail with usage/discovery status"
	[ ! -s "$TMP/actual" ] || fail "invalid selection emitted partial success"
	grep -Eqi "$diagnostic" "$TMP/error" || { cat "$TMP/error" >&2; fail "missing corrective diagnostic"; }
}
reject boundary-only --declared "$boundary" scripts/upgrade.sh
reject 'diff|changed' --gate pre-pr
reject 'gate' --gate invented unrelated.md
printf '#!/usr/bin/env bash\n# harness-sensor-trigger: invented\n:\n' >"$FIX/tests/scripts/test_invalid.sh"
reject 'metadata|trigger' --gate pre-pr unrelated.md
printf '#!/usr/bin/env bash\n# harness-sensor-trigger: maintenance\n:\n' >"$FIX/tests/scripts/test_invalid.sh"
reject 'depend' --gate maintenance
printf '#!/usr/bin/env bash\n# harness-sensor-depends: ../outside\n:\n' >"$FIX/tests/scripts/test_invalid.sh"
reject 'depend|unsafe' --gate pre-pr unrelated.md
printf '#!/usr/bin/env bash\n# harness-sensor-deletes: ../outside\n:\n' >"$FIX/tests/scripts/test_invalid.sh"
reject 'depend|unsafe' --gate pre-pr unrelated.md
printf '#!/usr/bin/env bash\n# harness-sensor-deletes: profiles/*\n# harness-sensor-deletes: scripts/*\n:\n' >"$FIX/tests/scripts/test_invalid.sh"
reject 'metadata' --gate pre-pr unrelated.md

source_resolve() {
	"$ROOT/scripts/validation/affected-sensors.sh" "$@" >"$TMP/source"
}
git -C "$ROOT" ls-tree -r --name-only v0.45.2 -- tests/scripts tests/meta >"$TMP/baseline-tree"
grep -E '/test_[^/]*\.sh$' "$TMP/baseline-tree" \
	| grep -Ev '/(lib|helpers|fixtures)/' >"$TMP/baseline-sensors"
[ -s "$TMP/baseline-sensors" ] || fail "pre-layout identity baseline unavailable"
awk '
	/^layout_moves:/ { active=1; next }
	active && /^[^ #]/ { exit }
	active && /^  - from:/ { old=$3 }
	active && /^    to:/ { print old "\t" $2 }
' "$ROOT/docs/harness-contract.yml" >"$TMP/moves"
: >"$TMP/expected-identities"
while IFS= read -r old; do
	case "$old" in
		# #496 retired structural/ceremony checks; #517 withdrew Claude support.
		# #550 retired prose-only checks.
		tests/meta/test_finish_lib_extracted.sh|tests/scripts/test_fixture_adoption.sh|\
		tests/scripts/test_trace_feature_start_evidence.sh|tests/scripts/test_claude_adapter.sh|\
		tests/scripts/test_doctrine_retired_vocab.sh|tests/scripts/test_loop2_single_review_doctrine.sh|\
		tests/scripts/test_reviewer_end_of_issue_contract.sh|tests/scripts/test_repair_review_mode.sh)
			[ ! -e "$ROOT/$old" ] || fail "retired obligation restored: $old"
			continue ;;
	esac
	canonical="$(awk -F '\t' -v path="$old" '$1==path {print $2}' "$TMP/moves")"
	printf '%s\n' "${canonical:-$old}" >>"$TMP/expected-identities"
done <"$TMP/baseline-sensors"
# Include identities added during the series, not just the release baseline.
awk -F '\t' '$2 ~ /^tests\/.*\/test_[^\/]*\.sh$/ {print $2}' "$TMP/moves" >>"$TMP/expected-identities"
LC_ALL=C sort -u "$TMP/expected-identities" >"$TMP/intended"
source_resolve --list
check_identity_parity() {
	local inventory="$1" identity
	while IFS= read -r identity; do
		[ "$(grep -Fxc "$identity" "$inventory")" -eq 1 ] \
			|| fail "intended pre-series/mapped sensor not discovered exactly once: $identity"
	done <"$TMP/intended"
	if grep -E '/(lib|helpers|fixtures)/' "$inventory"; then fail "helper became an executable sensor"; fi
}
check_identity_parity "$TMP/source"
identity="$(head -1 "$TMP/intended")"
grep -Fxv "$identity" "$TMP/source" >"$TMP/missing"
if (check_identity_parity "$TMP/missing") >"$TMP/parity-error" 2>&1; then
	fail "identity parity accepted omitted coverage"
fi
cp "$TMP/source" "$TMP/duplicate"
printf '%s\n' "$identity" >>"$TMP/duplicate"
if (check_identity_parity "$TMP/duplicate") >"$TMP/parity-error" 2>&1; then
	fail "identity parity accepted duplicate execution identity"
fi
fleet=tests/scripts/fleet/test_fleet.sh
prompt=.github/prompts/audit-sweep.prompt.md
source_resolve --gate pre-pr "$prompt"
if grep -Fxq "$fleet" "$TMP/source"; then fail "unrelated prompt selected Fleet"; fi
for dependency in scripts/fleet.sh scripts/fleet/setup.sh scripts/fleet/recovery \
	scripts/lifecycle/{project_status,status_core,status_report,status.html,boards/github} \
	scripts/lib/github-identity-lib.sh scripts/validation/{review-gate,verify-sensor-evidence}.sh \
	tests/src/test_fleet_recovery.py tests/conftest.py; do
	source_resolve --gate pre-pr "$prompt" "$dependency"
	grep -Fxq "$fleet" "$TMP/source" || fail "Fleet omitted for $dependency"
done
source_resolve --gate pre-pr unrelated-product.txt
scoped=(
	tests/scripts/maintenance/test_audit_sweep.sh
	tests/scripts/test_copilot_log_review_recipes.sh
	tests/scripts/test_economics_span.sh
	tests/meta/test_archived_reports.sh
	tests/scripts/maintenance/test_release_workflow.sh
	tests/scripts/maintenance/test_release_lock_sync.sh
	tests/scripts/maintenance/test_install_harness_tombstone_history.sh
)
for sensor in "${scoped[@]}"; do
	if grep -Fxq "$sensor" "$TMP/source"; then fail "$sensor still runs for unrelated final gates"; fi
done
for sensor in "${scoped[@]}"; do
	source_resolve --gate pre-pr "$sensor"
	grep -Fxq "$sensor" "$TMP/source" || fail "$sensor omitted its own change"
done
source_resolve scripts/lib/lifecycle-runtime-lib.sh
grep -Fxq tests/scripts/lifecycle/test_create_pr_sensor_gate.sh "$TMP/source" \
	|| fail "implicit fixture dependency omitted the publication consumer"
source_resolve --gate pre-pr scripts/lib/trace-lib.sh
for sensor in tests/scripts/test_economics_span.sh tests/scripts/test_trace_lib_redaction.sh; do
	grep -Fxq "$sensor" "$TMP/source" || fail "shared trace dependency omitted $sensor"
done
source_resolve --gate maintenance
for sensor in tests/scripts/maintenance/test_audit_sweep.sh tests/scripts/test_copilot_log_review_recipes.sh tests/meta/test_archived_reports.sh; do
	grep -Fxq "$sensor" "$TMP/source" || fail "explicit maintenance omitted $sensor"
done
source_resolve --gate release
for sensor in tests/scripts/maintenance/test_release_workflow.sh tests/scripts/maintenance/test_release_lock_sync.sh tests/scripts/maintenance/test_install_harness_tombstone_history.sh; do
	grep -Fxq "$sensor" "$TMP/source" || fail "release omitted $sensor"
done
grep -Fxq 'tests/meta/test_*.sh' "$ROOT/tests/harness-dev-sensors.txt" \
	|| fail "source policy assertions must not ship as adopter sensors"
source_resolve --gate pre-pr scripts/lib/reconcile-lib.sh
grep -Fxq tests/scripts/maintenance/test_install_harness_tombstone_history.sh "$TMP/source" \
	|| fail "retirement acceptance omitted the actual reconciliation dependency"

# Real deletion history, policy metadata and runner; no source-suite replay.
HISTORY="$TMP/history"
mkdir -p "$HISTORY/scripts/validation" "$HISTORY/scripts/lib" "$HISTORY/scripts/maintenance" "$HISTORY/tests/scripts"
cp "$ROOT/scripts/run-sensors.sh" "$HISTORY/scripts/"
cp "$ROOT/scripts/lib/test-budget-lib.sh" "$HISTORY/scripts/lib/"
cp "$ROOT/scripts/maintenance/check-install-harness-tombstones.sh" "$HISTORY/scripts/maintenance/"
cp "$ROOT/scripts/validation/"{run-sensors,affected-sensors}.sh "$HISTORY/scripts/validation/"
printf '#!/usr/bin/env bash\nbash -n scripts/run-sensors.sh\n' >"$HISTORY/scripts/validation/check-shell.sh"
chmod +x "$HISTORY/scripts/validation/check-shell.sh"
cp "$ROOT/scripts/lib/trace-lib.sh" "$HISTORY/scripts/lib/"
{
	printf '#!/usr/bin/env bash\n'
	grep '^# harness-sensor-' "$ROOT/tests/scripts/maintenance/test_install_harness_tombstone_history.sh"
	printf 'bash scripts/maintenance/check-install-harness-tombstones.sh .\n'
} >"$HISTORY/tests/scripts/test_history.sh"
printf '#!/usr/bin/env bash\nexit 0\n' >"$HISTORY/tests/scripts/test_routine.sh"
printf '#!/usr/bin/env bash\n' >"$HISTORY/scripts/install-harness.sh"
: >"$HISTORY/scripts/install-harness.tombstones"
printf '/.copilot-tracking/\n' >"$HISTORY/.gitignore"
managed=(
	profiles/retired.profile.sh scripts/retired.sh tests/fixtures/retired.txt
	.github/instructions/retired.md .github/workflows/harness-smoke.yml
	docs/HARNESS.md optional/runtime-adapters/retired.sh VERSION
)
for path in "${managed[@]}"; do
	mkdir -p "$HISTORY/$(dirname "$path")"
	printf 'managed fixture\n' >"$HISTORY/$path"
done
git -C "$HISTORY" init -q -b main
git -C "$HISTORY" config user.name "Harness Test"
git -C "$HISTORY" config user.email "harness-test@example.invalid"
git -C "$HISTORY" config commit.gpgsign false
git -C "$HISTORY" add .
git -C "$HISTORY" commit -qm 'test: managed history baseline'
git -C "$HISTORY" update-ref refs/remotes/origin/main HEAD
printf 'ordinary update\n' >>"$HISTORY/profiles/retired.profile.sh"
git -C "$HISTORY" commit -qam 'test: ordinary profile update'
(cd "$HISTORY" && ./scripts/run-sensors.sh --gate pre-pr) >"$TMP/history.out" 2>&1 \
	|| { cat "$TMP/history.out" >&2; fail "ordinary update gate failed"; }
grep -q 'scope=applicable ran=1 failed=0$' "$TMP/history.out" \
	|| fail "ordinary profile update must not replay deletion history"
history_base="$(git -C "$HISTORY" rev-parse HEAD)"
git -C "$HISTORY" update-ref refs/remotes/origin/main "$history_base"
: >"$TMP/deletion-ledger"
for path in "${managed[@]}"; do
	digest="$(shasum -a 256 "$HISTORY/$path" | awk '{print $1}')"
	rm "$HISTORY/$path"
	for phase in unstaged staged; do
		if [ "$phase" = staged ]; then git -C "$HISTORY" add "$path"; fi
		"$HISTORY/scripts/validation/affected-sensors.sh" --gate pre-pr --diff origin/main >"$TMP/history.selected"
		grep -Fxq tests/scripts/test_history.sh "$TMP/history.selected" \
			|| fail "$phase deletion of $path omitted history acceptance"
	done
	git -C "$HISTORY" commit -qm 'test: managed deletion without ledger'
	printf '%s\t%s\n' "$digest" "$path" >>"$TMP/deletion-ledger"
	# Isolate the next root's staged/unstaged selection from earlier deletions.
	git -C "$HISTORY" update-ref refs/remotes/origin/main HEAD
done
# Reconstruct the combined deletion diff and run the real checker once per state.
git -C "$HISTORY" update-ref refs/remotes/origin/main "$history_base"
rc=0
(cd "$HISTORY" && ./scripts/run-sensors.sh --gate pre-pr) >"$TMP/history.out" 2>&1 || rc=$?
if [ "$rc" != 1 ] || ! grep -q 'missing managed deletion history' "$TMP/history.out"; then
	cat "$TMP/history.out" >&2
	fail "committed deletions did not fail the actual checker through the runner"
fi
while IFS= read -r row; do
	# Runner diagnostics strip the ledger's tab separator along with control bytes.
	grep -Fq "${row//$'\t'/}" "$TMP/history.out" \
		|| fail "checker omitted a managed root's missing final-upstream entry: $row"
done <"$TMP/deletion-ledger"
cp "$TMP/deletion-ledger" "$HISTORY/scripts/install-harness.tombstones"
git -C "$HISTORY" commit -qam 'test: acknowledge managed deletions'
(cd "$HISTORY" && ./scripts/run-sensors.sh --gate pre-pr) >"$TMP/history.out" 2>&1 \
	|| { cat "$TMP/history.out" >&2; fail "correct combined ledger failed"; }
printf 'bounded dispositions and known dependency obligations honored\n'
