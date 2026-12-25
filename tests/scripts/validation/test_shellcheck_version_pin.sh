#!/usr/bin/env bash
# Regression sensor (#369): CI installs ShellCheck from one pinned upstream
# version rather than the runner's mutable distro package.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
WORKFLOW="${ROOT}/.github/workflows/harness-smoke.yml"
INSTALLER="${ROOT}/scripts/install/install-ci-tool.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

version="$(awk -F= '$1 == "SHELLCHECK_VERSION_PIN" {print $2; exit}' "$INSTALLER")"
[ -n "$version" ] || fail "installer ShellCheck version pin is missing"
for workflow in "$WORKFLOW" "${ROOT}/profiles/adopter-smoke.yml"; do
  digest="$(awk '$1 == "SHELLCHECK_SHA256:" {print $2}' "$workflow")"
  grep -Fxq "SHELLCHECK_SHA256_PIN=$digest" "$INSTALLER" || fail "ShellCheck checksum parity differs"
  if grep -Eq '^  SHELLCHECK_VERSION:' "$workflow"; then
    fail "workflow must not duplicate the installer ShellCheck version pin"
  fi
  step="${TMP_DIR}/version-step.sh"
  awk '
    /^      - name: Resolve ShellCheck version from installer$/ { selected=1; next }
    selected && /^        run: \|$/ { running=1; next }
    selected && running && /^          / { print substr($0, 11); next }
    selected && running { exit }
  ' "$workflow" >"$step"
  [ -s "$step" ] || fail "workflow does not resolve its ShellCheck version from the installer"
  github_env="${TMP_DIR}/github-env-$(basename "$workflow")"
  env GITHUB_ENV="$github_env" bash "$step" || fail "workflow version resolution failed"
  resolved="$(awk -F= '$1 == "SHELLCHECK_VERSION" {print $2; exit}' "$github_env")"
  [ "$resolved" = "$version" ] || fail "workflow resolved a different ShellCheck version"
  grep -Fq 'run: ./scripts/install-ci-tool.sh shellcheck' "$workflow" \
    || fail "workflow does not use verified shared installation"
done
if grep -Eq 'apt-get install([[:space:]]+-y)?[[:space:]]+shellcheck' "$WORKFLOW"; then
  fail "workflow installs an unpinned distro ShellCheck package"
fi

printf 'ShellCheck CI version pin honored\n'
