#!/usr/bin/env bash
# Check the shared source/installed shell surface without executing sensors.
set -euo pipefail

case "${1:-}" in
  syntax|lint|frontmatter|all) MODE="$1" ;;
  *) printf 'usage: check-shell.sh syntax|lint|frontmatter|all\n' >&2; exit 2 ;;
esac
[ "$#" -eq 1 ] || { printf 'check-shell.sh: expected one mode\n' >&2; exit 2; }

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
roots=()
for directory in scripts profiles tests/scripts tests/meta tests/evals/bin; do
  [ ! -d "$directory" ] || roots+=("$directory")
done
[ "${#roots[@]}" -gt 0 ] || { printf 'check-shell.sh: no shell roots found\n' >&2; exit 1; }
if ! discovered="$(find "${roots[@]}" -type d -name fixtures -prune -o \
  -type f -name '*.sh' -print | LC_ALL=C sort -u)"; then
  printf 'check-shell.sh: shell discovery failed\n' >&2
  exit 1
fi
[ -n "$discovered" ] || { printf 'check-shell.sh: no shell files found\n' >&2; exit 1; }
files=()
while IFS= read -r file; do
  [ -n "$file" ] && files+=("$file")
done <<<"$discovered"
run_syntax() {
  for file in "${files[@]}"; do
    bash -n "$file"
  done
}

run_lint() {
  shellcheck_pin_file="${ROOT}/scripts/install/install-ci-tool.sh"
  shellcheck_pin="$(awk -F= '$1 == "SHELLCHECK_VERSION_PIN" { print $2; exit }' "$shellcheck_pin_file")"
  [ -n "$shellcheck_pin" ] || {
    printf 'check-shell.sh: could not resolve pinned ShellCheck version\n' >&2
    exit 1
  }
  if command -v shellcheck >/dev/null 2>&1; then
    local_version="$(shellcheck --version 2>/dev/null | awk -F ': ' '$1 == "version" { print $2; exit }')"
  else
    local_version=""
  fi
  if [ "$local_version" != "$shellcheck_pin" ]; then
    # shellcheck disable=SC2016 # The dollar expansion is part of the literal corrective command.
    printf 'check-shell.sh: ShellCheck %s required (local: %s); run: ./scripts/install-ci-tool.sh shellcheck && export PATH="$HOME/.cache/harness-ci-tools/bin:$PATH"\n' \
      "$shellcheck_pin" "${local_version:-not installed}" >&2
    exit 1
  fi
  for file in "${files[@]}"; do
    case "$file" in
      scripts/fleet/*|tests/scripts/fleet/*|scripts/validation/check-shell.sh|tests/scripts/validation/test_shellcheck_version_pin.sh) continue ;;
    esac
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in
        *'|| grep '*|*'&& grep '* ) continue ;;
      esac
      stripped="${line#"${line%%[![:space:]]*}"}"
      case "$stripped" in
        '|| '*|'&& '*|'||'*|'&&'* ) continue ;;
      esac
      if [[ "$line" == *"| grep "* ]]; then
        before="${line%%| grep *}"
        before="${before%"${before##*[![:space:]]}"}"
        [[ "$before" == *"|" ]] && continue
        remainder="${line##*| grep }"
        options="${remainder%%[[:space:]]*}"
        if [[ "$options" =~ ^-[[:alnum:]]*q[[:alnum:]]*$ ]]; then
          printf 'check-shell.sh: forbidden pipefail-unsafe producer | grep -q in %s: %s\n' "$file" "$line" >&2
          exit 1
        fi
      fi
    done <"$file"
  done
  shellcheck -x "${files[@]}"
}

run_frontmatter() {
  bash "${ROOT}/tests/evals/bin/validate-customization-frontmatter.sh"
}

case "$MODE" in
  syntax) run_syntax ;;
  lint) run_lint ;;
  frontmatter) run_frontmatter ;;
  all)
    run_syntax
    run_lint
    run_frontmatter
    ;;
esac
