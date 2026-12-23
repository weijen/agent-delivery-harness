#!/usr/bin/env bash
# harness-sensor-depends: .github/skills/harness-doctor/*
# The harness-doctor skill ships unmodified third-party files. Each one must match
# the Git blob ID recorded for it in the skill's THIRD-PARTY-NOTICES.md table.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_DIR="${ROOT}/.github/skills/harness-doctor"
EXPECTED=(LICENSE-Anthropic.txt references/harness-audit.md references/prompt-audit.md)

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

verify_copies() {
  local dir="$1" file recorded actual
  for file in "${EXPECTED[@]}"; do
    [ -f "${dir}/${file}" ] || { printf 'missing file: %s\n' "$file"; return 1; }
    recorded="$(awk -F'|' -v link="](${file})" '
      index($2, link) && match($4, /[0-9a-f]+/) { print substr($4, RSTART, RLENGTH) }
    ' "${dir}/THIRD-PARTY-NOTICES.md")"
    [ "${#recorded}" -eq 40 ] || { printf 'no single blob ID recorded for: %s\n' "$file"; return 1; }
    actual="$(git hash-object --no-filters "${dir}/${file}")"
    [ "$actual" = "$recorded" ] \
      || { printf 'changed copy: %s (recorded %s, found %s)\n' "$file" "$recorded" "$actual"; return 1; }
  done
}

result="$(verify_copies "${SKILL_DIR}")" || fail "$result"

for file in "${EXPECTED[@]}"; do
  rm -rf "${TMP_DIR}/skill"
  cp -R "${SKILL_DIR}" "${TMP_DIR}/skill"
  printf '\n' >>"${TMP_DIR}/skill/${file}"
  if result="$(verify_copies "${TMP_DIR}/skill")"; then
    fail "a changed copy was accepted: ${file}"
  fi
  [[ "$result" == "changed copy: ${file}"* ]] || fail "wrong diagnostic for ${file}: ${result}"
done

printf 'PASS: harness-doctor third-party files match their recorded blob IDs.\n'
