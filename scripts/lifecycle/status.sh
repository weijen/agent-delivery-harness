#!/usr/bin/env bash
set -euo pipefail

scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
# shellcheck source=scripts/lib/github-identity-lib.sh
source "$scripts/lib/github-identity-lib.sh"
if [ "${1:-}" = --identify ]; then
  root="$(harness_identity_repo_root "$2")"
  cd "$root"
  harness_identity_activate "$root"
  printf '%s\n' "$root" "$HARNESS_GH_ACCOUNT"
  gh repo view --json nameWithOwner --jq .nameWithOwner
  exit
fi
unset GH_TOKEN GITHUB_TOKEN
root="$(harness_identity_repo_root "$scripts")"
exec python3 "$scripts/lifecycle/status" "$root" "$@"
