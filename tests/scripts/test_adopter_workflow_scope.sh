#!/usr/bin/env bash
# The adopter sensor step, run in a small project made by the real installer.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=tests/scripts/lib/workflow-fixture.sh
source "${ROOT}/tests/scripts/lib/workflow-fixture.sh"
# shellcheck source=tests/scripts/lib/installer-fixture.sh
source "${ROOT}/tests/scripts/lib/installer-fixture.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
fail() { printf 'adopter-workflow-scope: %s\n' "$*" >&2; cat "${TMP_DIR}/step.out" >&2 || true; exit 1; }
write_sensor() {
	# shellcheck disable=SC2016 # The sensor expands RAN when it runs.
	printf '#!/usr/bin/env bash\necho %s >>"$RAN"\n' "$2" >"$1/tests/scripts/test_$2.sh"
}

SOURCE="${TMP_DIR}/source"
TARGET="${TMP_DIR}/project"
WORKFLOW=.github/workflows/harness-smoke.yml
installer_fixture_source "$SOURCE"
mkdir -p "${SOURCE}/scripts/validation" "${SOURCE}/profiles" "${SOURCE}/tests/scripts" "$TARGET"
cp "${ROOT}/profiles/adopter-smoke.yml" "${SOURCE}/profiles/"
for asset in scripts/validation/affected-sensors.sh scripts/validation/validate.sh scripts/lib/test-budget-lib.sh \
	scripts/run-sensors.sh scripts/validation/run-sensors.sh; do
	cp "${ROOT}/${asset}" "${SOURCE}/${asset}"
	printf '%s\n' "$asset" >>"${SOURCE}/scripts/install-harness.assets"
done
printf '#!/usr/bin/env bash\nexit 0\n' >"${SOURCE}/scripts/validation/check-shell.sh"
chmod +x "${SOURCE}/scripts/validation/check-shell.sh"
printf '%s\n' scripts/validation/check-shell.sh >>"${SOURCE}/scripts/install-harness.assets"
for name in one two; do
	write_sensor "$SOURCE" "$name"
	printf 'tests/scripts/test_%s.sh\n' "$name" >>"${SOURCE}/scripts/install-harness.assets"
done
printf '%s\n' "$WORKFLOW" >>"${SOURCE}/scripts/install-harness.assets"
"${SOURCE}/scripts/install-harness.sh" "$TARGET" --write >"${TMP_DIR}/step.out" 2>&1 || fail "installation failed"
extract_workflow_step "${TARGET}/${WORKFLOW}" core_sensors "${TMP_DIR}/step.sh"

project_git() { git -C "$TARGET" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false "$@"; }
commit() { project_git add -A && project_git commit -qm "$1"; }
project_git init -q -b main
echo app >"${TARGET}/app.txt"
commit base

export RAN="${TMP_DIR}/ran"
# expect <description> <base> <sensors that must run> <reason>
expect() {
	: >"$RAN"
	(cd "$TARGET" && SENSOR_DIFF_BASE="$2" bash "${TMP_DIR}/step.sh") >"${TMP_DIR}/step.out" 2>&1 \
		|| fail "$1: the step failed"
	[ "$(tr '\n' ' ' <"$RAN")" = "$3" ] || fail "$1: ran '$(tr '\n' ' ' <"$RAN")', expected '$3'"
	grep -Fq "$4" "${TMP_DIR}/step.out" || fail "$1: the reason is missing"
}
SKIPPED='No harness file changed'
CHANGED='Harness files changed'
UNKNOWN='Cannot determine the changed files'

echo change >>"${TARGET}/app.txt"
commit app
expect 'project change without project tests' HEAD~1 '' "$SKIPPED"
project_git update-ref refs/remotes/origin/main HEAD~1
(cd "$TARGET" && ./scripts/run-sensors.sh --gate pre-pr) >"${TMP_DIR}/step.out" 2>&1 \
	|| fail 'installed local gate failed without project sensors'
[ ! -s "$RAN" ] || fail 'unchanged installed sensors ran without project sensors'
grep -Fq 'ran=0 failed=0' "${TMP_DIR}/step.out" || fail 'empty local selection misreported'

write_sensor "$TARGET" project
echo '# customised' >>"${TARGET}/tests/scripts/test_two.sh"
commit 'project tests'
echo change >>"${TARGET}/app.txt"
commit app
expect 'project change' HEAD~1 'project two ' "$SKIPPED"
project_git update-ref refs/remotes/origin/main HEAD~1
: >"$RAN"
(cd "$TARGET" && ./scripts/run-sensors.sh --gate pre-pr) >"${TMP_DIR}/step.out" 2>&1 \
	|| fail 'installed local final gate failed'
[ "$(LC_ALL=C sort "$RAN" | tr '\n' ' ')" = 'project two ' ] \
	|| fail "local product-only gate ran: $(tr '\n' ' ' <"$RAN")"
expect 'missing base' '' 'one project two ' "$UNKNOWN"
BASE="$(project_git rev-parse HEAD)"

for change in 'edit scripts/init.sh' "edit ${WORKFLOW}" 'edit .harness-lock' \
	'rename scripts/init.sh' 'delete scripts/init.sh'; do
	path="${TARGET}/${change#* }"
	case "$change" in
		'edit .harness-lock')
			awk -F '\t' 'BEGIN { OFS = "\t" } NR == 2 { $1 = sprintf("%064d", 1) } { print }' \
				"$path" >"${TMP_DIR}/lock-upgrade"
			mv "${TMP_DIR}/lock-upgrade" "$path"
			;;
		edit*) echo '# edited' >>"$path" ;;
		rename*) mv "$path" "${TARGET}/renamed.sh" ;;
		delete*) rm "$path" ;;
	esac
	commit "$change"
	if [ "$change" = 'edit .harness-lock' ]; then
		expect 'harness upgrade ownership-lock change' "$BASE" 'one project two ' "$CHANGED"
	else
		expect "$change" "$BASE" 'one project two ' "$CHANGED"
	fi
	project_git reset -q --hard "$BASE"
done

cp "${TARGET}/.harness-lock" "${TMP_DIR}/lock.saved"
rm "${TARGET}/.harness-lock"
commit 'no install record'
expect 'missing install record' HEAD 'one project two ' "$UNKNOWN"
project_git update-ref refs/remotes/origin/main HEAD~1
: >"$RAN"
(cd "$TARGET" && ./scripts/run-sensors.sh --gate pre-pr) >"${TMP_DIR}/step.out" 2>&1 \
	|| fail 'installed local gate failed without lock'
[ "$(LC_ALL=C sort "$RAN" | tr '\n' ' ')" = 'one project two ' ] \
	|| fail 'missing lock omitted installed sensors'

cp "${TMP_DIR}/lock.saved" "${TARGET}/.harness-lock"
rm "${TARGET}/.harness-lock"
ln -s missing-lock "${TARGET}/.harness-lock"
commit 'unreadable install record'
expect 'unreadable install record' HEAD 'one project two ' "$UNKNOWN"
rm "${TARGET}/.harness-lock"
cp "${TMP_DIR}/lock.saved" "${TARGET}/.harness-lock"

echo 'bad lock data' >>"${TARGET}/.harness-lock"
commit 'invalid install record'
expect 'invalid install record' HEAD 'one project two ' "$UNKNOWN"
printf 'adopter workflow scope honored\n'
