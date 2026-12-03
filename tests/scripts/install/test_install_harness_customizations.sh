#!/usr/bin/env bash
# Native Copilot discovery and ownership-safe migration of legacy customizations.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=tests/scripts/lib/installer-fixture.sh
source "${ROOT}/tests/scripts/lib/installer-fixture.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

assets=(
	instructions/harness.instructions.md
	agents/code-review-subagent.agent.md
	skills/code-review/SKILL.md
	prompts/session-ritual.prompt.md
)
SOURCE="${TMP_DIR}/source"
installer_fixture_source "$SOURCE"
for asset in "${assets[@]}"; do
	native=".github/${asset}"
	grep -Fxq "$native" "${ROOT}/scripts/install-harness.assets" \
		|| fail "native customization is not installed: ${native}"
	mkdir -p "${SOURCE}/$(dirname "$native")"
	cp "${ROOT}/${native}" "${SOURCE}/${native}"
	printf '%s\n' "$native" >>"${SOURCE}/scripts/install-harness.assets"
	printf '  - from: .copilot/%s\n    to: %s\n' "$asset" "$native" \
		>>"${SOURCE}/docs/harness-contract.yml"
	digest="$(printf 'legacy %s\n' "$asset" | shasum -a 256 | awk '{print $1}')"
	printf '%s\t.copilot/%s\n' "$digest" "$asset" >>"${SOURCE}/scripts/install-harness.tombstones"
done

legacy_target() {
	local target="$1" asset digest
	mkdir -p "${target}/.vscode"
	printf '{"editor.tabSize": 4}\n' >"${target}/.vscode/settings.json"
	for asset in "${assets[@]}"; do
		mkdir -p "${target}/.copilot/$(dirname "$asset")"
		printf 'legacy %s\n' "$asset" >"${target}/.copilot/${asset}"
		digest="$(shasum -a 256 "${target}/.copilot/${asset}" | awk '{print $1}')"
		printf '%s\t.copilot/%s\n' "$digest" "$asset" >>"${target}/.harness-lock"
	done
}

clean="${TMP_DIR}/clean"
legacy_target "$clean"
"${SOURCE}/scripts/install-harness.sh" "$clean" --update >"${TMP_DIR}/clean.log" 2>&1 \
	|| { cat "${TMP_DIR}/clean.log" >&2; fail "owned migration failed"; }
for asset in "${assets[@]}"; do
	cmp -s "${SOURCE}/.github/${asset}" "${clean}/.github/${asset}" \
		|| fail "native asset was not installed verbatim: ${asset}"
	[ ! -e "${clean}/.copilot/${asset}" ] || fail "owned legacy duplicate survived: ${asset}"
done
"${SOURCE}/scripts/install-harness.sh" "$clean" --update >"${TMP_DIR}/repeat.log" 2>&1 \
	|| fail "clean migration is not idempotent"

diverged="${TMP_DIR}/diverged"
legacy_target "$diverged"
printf 'adopter customization\n' >>"${diverged}/.copilot/skills/code-review/SKILL.md"
printf '.copilot/prompts/*\n' >"${diverged}/.harness-keep"
awk -F '\t' '$2 != ".copilot/instructions/harness.instructions.md"' \
	"${diverged}/.harness-lock" >"${TMP_DIR}/lock"
mv "${TMP_DIR}/lock" "${diverged}/.harness-lock"
if "${SOURCE}/scripts/install-harness.sh" "$diverged" --update >"${TMP_DIR}/diverged.log" 2>&1; then
	fail "customized and unknown-owner legacy assets must conflict"
fi
for asset in instructions/harness.instructions.md skills/code-review/SKILL.md; do
	[ -s "${diverged}/.copilot/${asset}.rej" ] || fail "missing actionable rejection: ${asset}"
	[ -f "${diverged}/.copilot/${asset}" ] || fail "lost conflicting legacy asset: ${asset}"
done
grep -Fq 'adopter customization' "${diverged}/.copilot/skills/code-review/SKILL.md" \
	|| fail "adopter customization was overwritten"
grep -Fq 'ownership unknown' "${TMP_DIR}/diverged.log" \
	|| fail "identical legacy bytes were treated as ownership proof"
[ -f "${diverged}/.copilot/prompts/session-ritual.prompt.md" ] \
	|| fail "protected legacy prompt was removed"
[ ! -e "${diverged}/.copilot/prompts/session-ritual.prompt.md.rej" ] \
	|| fail "protected legacy prompt received a rejection"
[ ! -e "${diverged}/.copilot/agents/code-review-subagent.agent.md" ] \
	|| fail "unmodified owned legacy agent was not removed"
cmp -s "${clean}/.vscode/settings.json" "${diverged}/.vscode/settings.json" \
	|| fail "project-owned editor settings were changed"

printf 'native customization installation and safe migration passed\n'
