#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SMOKE="${ROOT}/.github/workflows/harness-smoke.yml"
PYTHON="${ROOT}/.github/workflows/python-ci.yml"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
	printf 'ci-gate-ownership: %s\n' "$*" >&2
	exit 1
}

count_literal() {
	local literal="$1" path count=0 occurrences
	for path in "$SMOKE" "$PYTHON"; do
		occurrences="$(grep -Fc "$literal" "$path" || true)"
		count=$((count + occurrences))
	done
	printf '%s\n' "$count"
}

assert_owner() {
	local gate="$1" literal="$2" owner="$3"
	[ "$(count_literal "$literal")" -eq 1 ] \
		|| fail "${gate} must have exactly one workflow owner"
	grep -Fq "$literal" "$owner" \
		|| fail "${gate} is not owned by $(basename "$owner")"
}

extract_shell_step() {
	local workflow="$1" name="$2" output="$3"
	awk -v name="$name" '
		/^      - / { selected=0; body=0 }
		$0 ~ "name: " name "$" { selected=1 }
		selected && /run: / {
			if (/run: \|$/) { body=1; next }
			sub(/^.*run: /, ""); print; next
		}
		body && /^          / { print substr($0, 11) }
	' "$workflow" >"$output"
	[ -s "$output" ] || fail "shell step missing: ${name}"
}

FIX="${TMP_DIR}/repo"
mkdir -p "$FIX" "${TMP_DIR}/bin"
paths=(scripts/flat.sh scripts/lifecycle/nested.sh scripts/lib/shared.sh
	tests/scripts/test_flat.sh tests/scripts/nested/test_nested.sh tests/scripts/lib/helper.sh
	tests/meta/test_flat.sh tests/meta/nested/test_nested.sh profiles/example.profile.sh
	tests/evals/bin/tool.sh scripts/trace/writer.sh
	tests/scripts/trace/test_writer.sh)
for path in "${paths[@]}"; do
	mkdir -p "${FIX}/$(dirname "$path")"
	printf '#!/usr/bin/env bash\nset -euo pipefail\n:\n' >"${FIX}/${path}"
done
if [ -f "${ROOT}/scripts/validation/check-shell.sh" ]; then
	mkdir -p "${FIX}/scripts/validation"
	cp "${ROOT}/scripts/validation/check-shell.sh" "${FIX}/scripts/validation/"
	paths+=(scripts/validation/check-shell.sh)
fi
mkdir -p "${FIX}/tests/evals/bin" "${FIX}/.github/workflows"
cp "${ROOT}/tests/evals/bin/validate-customization-frontmatter.sh" "${FIX}/tests/evals/bin/"
cp "${ROOT}/.github/workflows/harness-smoke.yml" "${FIX}/.github/workflows/"
mkdir -p "${FIX}/scripts/install"
cp "${ROOT}/scripts/install/install-ci-tool.sh" "${FIX}/scripts/install/"
paths+=(scripts/install/install-ci-tool.sh tests/evals/bin/validate-customization-frontmatter.sh)
mkdir -p "${FIX}/tests/scripts/fixtures"
printf 'deliberately not shell\n' >"${FIX}/tests/scripts/fixtures/invalid.sh"
mkdir -p "${FIX}/optional/runtime-adapters"
printf 'retired adapter is not an active shell root\n' >"${FIX}/optional/runtime-adapters/retired.sh"
printf '%s\n' "${paths[@]}" | LC_ALL=C sort >"${TMP_DIR}/expected"
export REAL_BASH REAL_SHELLCHECK SHELL_INPUT_LOG
REAL_BASH="$(command -v bash)"
REAL_SHELLCHECK="$(command -v shellcheck)"
SHELL_INPUT_LOG="${TMP_DIR}/inputs"
cat >"${TMP_DIR}/bin/bash" <<'SH'
#!/bin/sh
if [ "${1:-}" = -n ]; then
	shift
	printf '%s\n' "$@" >>"$SHELL_INPUT_LOG.syntax"
	exec "$REAL_BASH" -n "$@"
fi
exec "$REAL_BASH" "$@"
SH
cat >"${TMP_DIR}/bin/shellcheck" <<'SH'
#!/bin/sh
if [ "${1:-}" = --version ]; then
	printf 'ShellCheck - shell script analysis tool\nversion: 0.12.0\n'
	exit 0
fi
for arg in "$@"; do
	case "$arg" in -*) ;; *) printf '%s\n' "$arg" >>"$SHELL_INPUT_LOG.lint";; esac
done
exec "$REAL_SHELLCHECK" "$@"
SH
chmod +x "${TMP_DIR}/bin/bash" "${TMP_DIR}/bin/shellcheck"
run_shell_step() {
	(cd "$FIX" && PATH="${TMP_DIR}/bin:${PATH}" bash "${TMP_DIR}/step.sh") \
		>"${TMP_DIR}/step.log" 2>&1
}
for workflow in "$SMOKE" "${ROOT}/profiles/adopter-smoke.yml"; do
	extract_shell_step "$workflow" 'Run (installed )?static shell and frontmatter checks' "${TMP_DIR}/step.sh"
	printf '#!/usr/bin/env bash\nif then\n' >"${FIX}/scripts/lifecycle/nested.sh"
	if run_shell_step; then fail "$workflow missed nested syntax error"; fi
	grep -Fq 'scripts/lifecycle/nested.sh' "${TMP_DIR}/step.log" || fail "syntax diagnostic missing"
	printf '#!/usr/bin/env bash\n:\n' >"${FIX}/scripts/lifecycle/nested.sh"
	# shellcheck disable=SC2016 # Intentional lint finding.
	printf '#!/usr/bin/env bash\nprintf "%%s" $HOME\n' >"${FIX}/scripts/lib/shared.sh"
	if run_shell_step; then fail "$workflow missed nested lint error"; fi
	grep -Fq SC2086 "${TMP_DIR}/step.log" || fail "lint diagnostic missing"
	printf '#!/usr/bin/env bash\n:\n' >"${FIX}/scripts/lib/shared.sh"
	: >"$SHELL_INPUT_LOG.syntax"
	: >"$SHELL_INPUT_LOG.lint"
	run_shell_step || { cat "${TMP_DIR}/step.log"; fail "$workflow rejected valid files"; }
	for mode in syntax lint; do
		LC_ALL=C sort "$SHELL_INPUT_LOG.$mode" >"${TMP_DIR}/actual"
		cmp "${TMP_DIR}/expected" "${TMP_DIR}/actual" || fail "$workflow $mode incorrect file set or duplicates"
	done
done
assert_owner "Python static gates" './scripts/validation/python-gates.sh static' "$SMOKE"
assert_owner "Python tests" './scripts/validation/python-gates.sh test' "$SMOKE"
assert_owner "Python dependency sync" 'uv sync --all-groups' "$SMOKE"
assert_owner "Python lock integrity" 'uv lock --check' "$PYTHON"
assert_owner "applicable sensor execution" './scripts/run-sensors.sh --gate ci' "$SMOKE"
[ "$(count_literal './scripts/check-install-harness-tombstones.sh')" -eq 0 ] \
	|| fail "tombstone history must have one applicable sensor owner, not a second unconditional step"
[ "$(count_literal './scripts/maintenance/check-install-harness-tombstones.sh')" -eq 0 ] \
	|| fail "canonical tombstone checker must not duplicate applicable execution"
assert_owner "static shell and frontmatter checks" './scripts/validation/check-shell.sh all' "$SMOKE"
assert_owner "harness sensor suite" 'Run harness sensor suite' "$SMOKE"
grep -Fq './scripts/validation/check-shell.sh all' "$SMOKE" \
	|| fail "source CI does not use the unified static-check entry point"
grep -Fq './scripts/validation/check-shell.sh all' "${ROOT}/profiles/adopter-smoke.yml" \
	|| fail "adopter CI does not use the unified static-check entry point"
grep -Fq './scripts/validation/check-shell.sh all' "$ROOT/scripts/validation/run-sensors.sh" \
	|| fail "local final gate does not invoke the unified static-check entry point"
[ "$(count_literal 'run-l0-suite.sh')" -eq 0 ] \
	|| fail "source L0 functional coverage belongs to discovery, not a second evaluation run"

for workflow in "$SMOKE" "$PYTHON"; do
	if grep -Eq 'uv run (ruff|mypy|pytest)' "$workflow"; then
		fail "$(basename "$workflow") duplicates a Python gate command"
	fi
done

(
	cd "$ROOT"
	./scripts/validation/review-gate.sh ci-gate >/dev/null
) || fail "unique Harness Smoke ownership must satisfy the project CI coverage gate"

printf 'CI gate ownership is unique\n'
